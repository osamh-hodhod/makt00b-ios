import UIKit
import WebKit
import SafariServices

/// The only site the app shows inside itself. Everything else opens outside the app.
private let appHost = "chat.makt00b.workers.dev"
private let startURL = URL(string: "https://chat.makt00b.workers.dev/chat.html")!

final class ViewController: UIViewController, WKNavigationDelegate, WKUIDelegate {
    private var webView: WKWebView!

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 0.91, green: 0.93, blue: 0.96, alpha: 1)   // #e8eef6, same as the app's background

        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        // The default data store is persistent: the sign-in stored by the page survives closing the app.
        config.websiteDataStore = WKWebsiteDataStore.default()

        webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        webView.isOpaque = false
        webView.backgroundColor = view.backgroundColor
        webView.scrollView.contentInsetAdjustmentBehavior = .never   // the web view is pinned inside the safe area below
        webView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(webView)
        // Safe area: the page never sits under the notch, the home indicator or the status bar.
        let g = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: g.topAnchor),
            webView.bottomAnchor.constraint(equalTo: g.bottomAnchor),
            webView.leadingAnchor.constraint(equalTo: g.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: g.trailingAnchor),
        ])
        webView.load(URLRequest(url: startURL))
    }

    // MARK: Navigation: the chat stays inside, other links open outside

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url else { return decisionHandler(.cancel) }
        let scheme = url.scheme?.lowercased() ?? ""
        if scheme == "about" || scheme == "blob" || scheme == "data" { return decisionHandler(.allow) }
        if (scheme == "https" || scheme == "http"), url.host?.lowercased() == appHost {
            return decisionHandler(.allow)
        }
        // Another site, mailto:, tel: and so on.
        decisionHandler(.cancel)
        if navigationAction.targetFrame?.isMainFrame ?? true {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
        }
    }

    /// Links that ask for a new window (target=_blank, window.open): shown in the system's in-app browser,
    /// so the chat page keeps running underneath.
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = navigationAction.request.url, let scheme = url.scheme?.lowercased() {
            if scheme == "https" || scheme == "http" {
                present(SFSafariViewController(url: url), animated: true)
            } else {
                UIApplication.shared.open(url, options: [:], completionHandler: nil)
            }
        }
        return nil
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        webView.reload()   // iOS may stop the web process in the background; bring the page back
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        showRetry()
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        if (error as NSError).code != NSURLErrorCancelled { showRetry() }
    }

    private func showRetry() {
        guard presentedViewController == nil else { return }
        let a = UIAlertController(title: "مفيش اتصال بالنت", message: "No connection", preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "إعادة المحاولة / Retry", style: .default) { [weak self] _ in
            guard let self = self else { return }
            if self.webView.url == nil { self.webView.load(URLRequest(url: startURL)) } else { self.webView.reload() }
        })
        present(a, animated: true)
    }

    // MARK: Microphone (voice room). iOS also asks once with the NSMicrophoneUsageDescription text.

    @available(iOS 15.0, *)
    func webView(_ webView: WKWebView, requestMediaCapturePermissionFor origin: WKSecurityOrigin,
                 initiatedByFrame frame: WKFrameInfo, type: WKMediaCaptureType,
                 decisionHandler: @escaping (WKPermissionDecision) -> Void) {
        decisionHandler(origin.host.lowercased() == appHost && type != .camera ? .grant : .deny)
    }

    // MARK: JavaScript dialogs. The page uses alert, confirm and prompt, and WKWebView shows none of them by itself.

    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        let a = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "تمام", style: .default) { _ in completionHandler() })
        present(a, animated: true)
    }

    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        let a = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "إلغاء", style: .cancel) { _ in completionHandler(false) })
        a.addAction(UIAlertAction(title: "تمام", style: .default) { _ in completionHandler(true) })
        present(a, animated: true)
    }

    func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String, defaultText: String?,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (String?) -> Void) {
        let a = UIAlertController(title: nil, message: prompt, preferredStyle: .alert)
        a.addTextField { $0.text = defaultText }
        a.addAction(UIAlertAction(title: "إلغاء", style: .cancel) { _ in completionHandler(nil) })
        a.addAction(UIAlertAction(title: "تمام", style: .default) { _ in completionHandler(a.textFields?.first?.text) })
        present(a, animated: true)
    }
}
