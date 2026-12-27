import UIKit
import WebKit
import SafariServices
import AVFoundation
import UserNotifications

/// The only site the app shows inside itself. Everything else opens outside the app.
private let appHost = "chat.makt00b.workers.dev"
private let startURL = URL(string: "https://chat.makt00b.workers.dev/chat.html")!

final class ViewController: UIViewController, WKNavigationDelegate, WKUIDelegate, UNUserNotificationCenterDelegate {
    private var webView: WKWebView!
    private var voiceTimer: Timer?
    private var audioOn = false
    private var offlineView: UIView!
    private var offlineLabel: UILabel!
    private var httpFailAt = Date.distantPast
    private var lastUnread = -1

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
        buildOfflineView()
        // 1.1.0: unread private messages on the app icon, and a local notice. No push (APNs) service is used.
        let nc = UNUserNotificationCenter.current()
        nc.delegate = self
        // -makt00bNoPrompt is used by the build machine only: the system's permission dialog
        // would otherwise sit on top of the page in the launch screenshot.
        if !ProcessInfo.processInfo.arguments.contains("-makt00bNoPrompt") {
            nc.requestAuthorization(options: [.alert, .badge, .sound]) { _, _ in }
        }
        webView.load(URLRequest(url: startURL))
        // 1.0.1: while the page is inside a voice room, keep an active audio session so iOS lets the app keep playing the room (and keep the microphone session) in the background.
        voiceTimer = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in self?.checkVoice(); self?.checkUnread() }
        NotificationCenter.default.addObserver(self, selector: #selector(audioInterrupted(_:)), name: AVAudioSession.interruptionNotification, object: nil)
    }

    // MARK: Voice room in the background (needs UIBackgroundModes=audio in Info.plist)

    private func checkVoice() {
        webView.evaluateJavaScript("(function(){try{return !!(window.voiceChatOk&&window.voiceChatOk())}catch(e){return false}})()") { [weak self] r, _ in
            guard let self = self else { return }
            let inRoom = (r as? Bool) == true
            if inRoom && !self.audioOn { self.setAudio(true) }
            else if !inRoom && self.audioOn { self.setAudio(false) }
        }
    }

    private func setAudio(_ on: Bool) {
        let s = AVAudioSession.sharedInstance()
        do {
            if on {
                try s.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetooth, .allowBluetoothA2DP])
                try s.setActive(true)
            } else {
                try s.setActive(false, options: .notifyOthersOnDeactivation)
            }
            audioOn = on
        } catch { audioOn = false }
    }

    @objc private func audioInterrupted(_ n: Notification) {
        // a call or another app took the audio: when it ends, take the session back if we are still in the room
        guard let v = n.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt, AVAudioSession.InterruptionType(rawValue: v) == .ended, audioOn else { return }
        try? AVAudioSession.sharedInstance().setActive(true)
    }

    // MARK: Native offline screen (1.1.0)

    private func buildOfflineView() {
        let v = UIView()
        v.backgroundColor = UIColor(red: 0.91, green: 0.93, blue: 0.96, alpha: 1)
        v.translatesAutoresizingMaskIntoConstraints = false
        v.isHidden = true
        let l = UILabel()
        l.numberOfLines = 0
        l.textAlignment = .center
        l.font = UIFont.systemFont(ofSize: 18)
        l.textColor = UIColor(red: 0.11, green: 0.17, blue: 0.23, alpha: 1)
        l.translatesAutoresizingMaskIntoConstraints = false
        let b = UIButton(type: .system)
        b.setTitle("إعادة المحاولة / Retry", for: .normal)
        b.titleLabel?.font = UIFont.boldSystemFont(ofSize: 18)
        b.translatesAutoresizingMaskIntoConstraints = false
        b.addTarget(self, action: #selector(retryTapped), for: .touchUpInside)
        v.addSubview(l)
        v.addSubview(b)
        view.addSubview(v)
        let g = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            v.topAnchor.constraint(equalTo: g.topAnchor),
            v.bottomAnchor.constraint(equalTo: g.bottomAnchor),
            v.leadingAnchor.constraint(equalTo: g.leadingAnchor),
            v.trailingAnchor.constraint(equalTo: g.trailingAnchor),
            l.centerYAnchor.constraint(equalTo: v.centerYAnchor, constant: -30),
            l.leadingAnchor.constraint(equalTo: v.leadingAnchor, constant: 24),
            l.trailingAnchor.constraint(equalTo: v.trailingAnchor, constant: -24),
            b.topAnchor.constraint(equalTo: l.bottomAnchor, constant: 24),
            b.centerXAnchor.constraint(equalTo: v.centerXAnchor),
        ])
        offlineView = v
        offlineLabel = l
    }

    private func showOffline(_ text: String) {
        offlineLabel.text = text
        offlineView.isHidden = false
        view.bringSubviewToFront(offlineView)
    }

    @objc private func retryTapped() {
        offlineLabel.text = "بحاول تاني... / Trying again..."
        if webView.url == nil { webView.load(URLRequest(url: startURL)) } else { webView.reload() }
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        offlineView.isHidden = true   // the page loaded: the offline screen goes away
    }

    // A server error (HTTP 500 and above) on the page itself shows the same screen instead of an error page.
    func webView(_ webView: WKWebView, decidePolicyFor navigationResponse: WKNavigationResponse,
                 decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
        if navigationResponse.isForMainFrame, let r = navigationResponse.response as? HTTPURLResponse, r.statusCode >= 500 {
            httpFailAt = Date()
            decisionHandler(.cancel)
            showOffline("السيرفر مشغول أو واقف دلوقتي. جرّب تاني بعد شوية. / The server is busy. Try again soon.")
            return
        }
        decisionHandler(.allow)
    }

    // MARK: Unread count on the app icon (1.1.0). The page puts "(n)" in its title when there are n unread private messages.

    private func checkUnread() {
        var n = 0
        if let t = webView.title, t.hasPrefix("("), let close = t.firstIndex(of: ")") {
            n = Int(t[t.index(after: t.startIndex)..<close]) ?? 0
        }
        if n == lastUnread { return }
        let was = lastUnread
        lastUnread = n
        if #available(iOS 16.0, *) {
            UNUserNotificationCenter.current().setBadgeCount(n) { _ in }
        } else {
            UIApplication.shared.applicationIconBadgeNumber = n
        }
        if was >= 0 && n > was {
            let c = UNMutableNotificationContent()
            c.title = "Makt00b"
            c.body = n == 1 ? "رسالة خاصة جديدة" : "\(n) رسائل خاصة غير مقروءة"
            c.sound = .default
            UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "pm-unread", content: c, trigger: nil)) { _ in }
        }
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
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
            if (scheme == "https" || scheme == "http"), url.host?.lowercased() == appHost, url.path.hasPrefix("/admin") {
                /* 1.1.1: the management page opens in this web view, not on top of it, so the chat page is not left running underneath */
                webView.load(URLRequest(url: url))
            } else if scheme == "https" || scheme == "http" {
                presentTop(SFSafariViewController(url: url))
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
        failed(error)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        failed(error)
    }

    private func failed(_ error: Error) {
        if (error as NSError).code == NSURLErrorCancelled { return }
        if Date().timeIntervalSince(httpFailAt) < 2 { return }   // the cancel that followed the server-error screen
        showOffline("مفيش اتصال بالنت أو السيرفر مش بيرد. اتأكد من النت وجرّب تاني. / No connection. Check the internet and try again.")
    }

    // MARK: Microphone (voice room). iOS also asks once with the NSMicrophoneUsageDescription text.

    @available(iOS 15.0, *)
    func webView(_ webView: WKWebView, requestMediaCapturePermissionFor origin: WKSecurityOrigin,
                 initiatedByFrame frame: WKFrameInfo, type: WKMediaCaptureType,
                 decisionHandler: @escaping (WKPermissionDecision) -> Void) {
        decisionHandler(origin.host.lowercased() == appHost && type != .camera ? .grant : .deny)
    }


    // MARK: 1.1.1 safe presenting. WebKit crashes the app if a JavaScript panel's completion handler is never called,
    // and UIKit silently refuses to present over a screen that is already busy. So: present on the top-most screen,
    // and when that is impossible answer the page at once.

    private func topMost() -> UIViewController {
        var t: UIViewController = self
        while let p = t.presentedViewController { t = p }
        return t
    }

    private func presentTop(_ vc: UIViewController) {
        let t = topMost()
        if t is UIAlertController || t.isBeingDismissed || t.isBeingPresented { return }
        t.present(vc, animated: true)
    }

    private func showPanel(_ a: UIAlertController, onFail: @escaping () -> Void) {
        let t = topMost()
        if view.window == nil || t is UIAlertController || t.isBeingDismissed || t.isBeingPresented { onFail(); return }
        t.present(a, animated: true)
    }

    // MARK: JavaScript dialogs. The page uses alert, confirm and prompt, and WKWebView shows none of them by itself.

    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        let a = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "تمام", style: .default) { _ in completionHandler() })
        showPanel(a, onFail: { completionHandler() })
    }

    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        let a = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "إلغاء", style: .cancel) { _ in completionHandler(false) })
        a.addAction(UIAlertAction(title: "تمام", style: .default) { _ in completionHandler(true) })
        showPanel(a, onFail: { completionHandler(false) })
    }

    func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String, defaultText: String?,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (String?) -> Void) {
        let a = UIAlertController(title: nil, message: prompt, preferredStyle: .alert)
        a.addTextField { $0.text = defaultText }
        a.addAction(UIAlertAction(title: "إلغاء", style: .cancel) { _ in completionHandler(nil) })
        a.addAction(UIAlertAction(title: "تمام", style: .default) { _ in completionHandler(a.textFields?.first?.text) })
        showPanel(a, onFail: { completionHandler(nil) })
    }
}
