# تطبيق Makt00b للآيفون — نسخة 1.1.0

مشروع Xcode كامل لتطبيق آيفون بيفتح الشات `https://chat.makt00b.workers.dev/chat.html` جوه التطبيق.
اسم التطبيق: **Makt00b** · معرّف الحزمة: **net.makt00b.chat** · أقل إصدار: **iOS 15.0**

أي تحديث للشات على السيرفر بيظهر في التطبيق لوحده، من غير ما تبني التطبيق تاني.

---

## مهم: اقرأ ده الأول

**المشروع ده متبناش ومتجرّبش على ماك ولا على آيفون.** اتكتب على جهاز لينكس، من غير Xcode ومن غير مترجم Swift. يعني:

- الملفات اتفحصت واحدة واحدة (البلِستات اتقرت ببرنامج، وملف المشروع اتقرا واتأكد إن بنيته سليمة)، لكن **مفيش مترجم شاف الكود**.
- أول مرة تفتحه في Xcode ممكن يظهر خطأ بناء أو تحذير. لو حصل، ابعتلي نص الخطأ بالحرف وأنا أصلحه.
- الإصدار اللي قبل ده (1.0.1) كان مبني على نفس الأساس، فالتوقّعات إنه يبني، بس ده توقّع مش إثبات.

**إيه الجديد في 1.1.0**

1. شاشة "مفيش نت" جوه التطبيق (مش رسالة تنبيه) فيها زرار **إعادة المحاولة**، بتظهر لما الصفحة متحمّلش أو السيرفر يرجّع خطأ 500 أو أكتر، وبتختفي لوحدها لما التحميل ينجح.
2. عدد الرسائل الخاصة غير المقروءة على أيقونة التطبيق (الرقم اللي على الأيقونة).
3. إشعار محلي بيظهر والتطبيق مفتوح لما عدد الرسائل يزيد.
4. ملف `Info.plist` جوه المشروع، ومشروع Xcode جاهز (`Makt00b.xcodeproj`) بيفتح بالدبل كليك من غير أي أدوات زيادة.
5. أوصاف الكاميرا والصور والميكروفون بالعربي والإنجليزي (عشان iOS ميرفضش الطلب).

---

## الخطوة 1: افتح المشروع

1. فك ضغط الـ zip. هتلاقي فولدر `Makt00b-iOS`.
2. دبل كليك على `Makt00b.xcodeproj` (أو `open Makt00b.xcodeproj` من الترمنال).
3. Xcode هيفتح على الماك. من الشريط اللي فوق اختار **Makt00b** (السهم اللي جنب اسم السكيم) واختار الآيفون أو المحاكي.

الشكل اللي هتلاقيه:

```
Makt00b-iOS/
  Makt00b.xcodeproj        مشروع Xcode الجاهز (مكتوب بالإيد)
  project.yml              نفس المشروع مكتوب كملف XcodeGen (بديل لو حبيت تولّد من جديد)
  Info.plist               إعدادات التطبيق (ميكروفون، كاميرا، صور، خلفية الصوت)
  Sources/AppDelegate.swift
  Sources/ViewController.swift   كل منطق التطبيق
  Resources/Assets.xcassets      أيقونة التطبيق
  .github/workflows/build-ipa.yml  بناء تلقائي لنسخة غير موقّعة على GitHub
```

---

## الخطوة 2: تغيير Team ID (التوقيع)

المشروع جاي بـ `DEVELOPMENT_TEAM` فاضي، عشان يفتح على أي ماك من غير أخطاء توقيع. لازم تحدد فريقك:

**الطريقة الأسهل من Xcode:**
1. من الشريط الشمال اختار المشروع (الأيقونة الزرقا فوق) ثم التارجت **Makt00b**.
2. افتح تبويب **Signing & Capabilities**.
3. علّم على **Automatically manage signing**.
4. من قايمة **Team** اختار حسابك (Apple ID العادي بيظهر هنا كـ "Personal Team").
5. لو ظهر خطأ "bundle identifier is not available" غيّر المعرّف (الخطوة 3).

**أو من الملف مباشرة:** افتح `Makt00b.xcodeproj/project.pbxproj` بأي محرر نصوص، ودوّر على `DEVELOPMENT_TEAM = "";` (مكررة مرتين) وحط كود الفريق بين العلامتين. كود الفريق بتلاقيه في developer.apple.com أو في Xcode.

بيانات حسابك وشهاداتك بتفضل على جهازك. **متبعتهمش في الشات ولا ترفعهم على المستودع.**

## الخطوة 3: تغيير معرّف الحزمة (لو محتاج)

لو `net.makt00b.chat` محجوز على حساب تاني، غيّره في مكانين (لازم يكونوا نفس القيمة):
- `project.yml` → `PRODUCT_BUNDLE_IDENTIFIER`
- `Makt00b.xcodeproj/project.pbxproj` → `PRODUCT_BUNDLE_IDENTIFIER = net.makt00b.chat;` (مرتين)

---

## الخطوة 4: شغّله على الآيفون

1. وصّل الآيفون بكابل واختاره من قايمة الأجهزة في Xcode.
2. اضغط ▶ (Run). أول مرة هيطلب منك تفعيل **وضع المطوّر**: الإعدادات > الخصوصية والأمان > **وضع المطوّر** > تشغيل > إعادة تشغيل الجهاز.
3. بعد أول تثبيت: الإعدادات > عام > **VPN وإدارة الجهاز** > اضغط اسم حسابك > **ثقة**.
4. افتح التطبيق واسمح بالميكروفون لما يسأل.

بالحساب المجاني التطبيق بيشتغل **7 أيام** وبعدها تعيد التثبيت من Xcode. الحد 3 تطبيقات.

---

## الخطوة 5: لو المشروع مش عايز يفتح

نسخة XcodeGen موجودة كبديل. على ماك فيه Homebrew:

```bash
brew install xcodegen
cd Makt00b-iOS
xcodegen generate
open Makt00b.xcodeproj
```

`xcodegen generate` بيكتب المشروع من `project.yml` من جديد، فلو عملت تعديل في `project.pbxproj` بالإيد، التوليد هيمسحه. عدّل في `project.yml` في الحالة دي.

---

## الخطوة 6: نسخة غير موقّعة من GitHub (لو مش عندك ماك)

الملف `.github/workflows/build-ipa.yml` جاهز: بيعمل مشروع بـ XcodeGen ويبني نسخة **من غير توقيع** على ماك مستضاف.

1. اعمل مستودع على GitHub (Public أفضل — بناء الماك بيتحسب بـ 10 أضعاف الدقايق في المستودعات الخاصة).
2. ارفع محتوى فولدر `Makt00b-iOS` كله، بما فيه `.github` و`Makt00b.xcodeproj` و`Info.plist`.
3. تبويب **Actions** > **Build unsigned IPA** > **Run workflow**.
4. نزّل الـ Artifact `Makt00b-unsigned-ipa`، فك الضغط، وهتلاقي `Makt00b-unsigned.ipa`.
5. وقّعه بنفسك: **Sideloadly** (sideloadly.io) أو **AltStore** بحساب Apple ID مجاني، أو بشهادة حساب مطوّر مدفوع.

---

## الإشعارات: إيه اللي شغال وإيه اللي لأ

**شغال في 1.1.0:**
- **الرقم على أيقونة التطبيق** بعدد الرسائل الخاصة غير المقروءة. التطبيق بيقرا الرقم من عنوان الصفحة (الصفحة بتحط `(3) Makt00b` في العنوان)، وبيتحدّث كل 3 ثواني وهو مفتوح، وبيتصفّر لما تقرا.
- **إشعار محلي** بيظهر والتطبيق مفتوح لما العدد يزيد.

**مش شغال، وده حد حقيقي مش نقص في الكود:**
- **إشعارات في الخلفية** (والتطبيق مقفول أو في الخلفية) **مستحيلة من غير APNs**: خدمة إشعارات Apple، وبتطلب **حساب مطوّر مدفوع** (99 دولار في السنة) وشهادة إشعارات وسيرفر يبعت للـ APNs. مفيش حاجة من دي موجودة دلوقتي، فالتطبيق مبنيبعتش إشعارات برا.
- إشعارات الويب العادية على الآيفون بتشتغل بس لما تضيف الموقع من Safari للشاشة الرئيسية (PWA). لو الإشعارات هي الأهم، الطريقة دي شغالة من غير أي حساب.

لو عايز إشعارات حقيقية في الخلفية بعدين: الحل هو APNs + حساب مدفوع، وأنا أضيف الكود وقتها.

---

## اختيار الصور والملفات

زراير "صورة" و"ملف" في صفحة الشات بتشتغل، لأن **WebKit نفسه** (محرك المتصفح جوه التطبيق) هو اللي بيفتح قايمة النظام: **مكتبة الصور / خد صورة / اختار ملف**. من غير أي كود زيادة ومن غير صلاحية صور (iOS بيستخدم منتقي النظام اللي مش بيطلب صلاحية).

**اللي مش موجود:** منتقي صور مخصص (PHPickerViewController) جوه التطبيق. السبب: ربطه بالصفحة محتاج واجهة JavaScript بين الصفحة والتطبيق، وقاعدة المشروع إن **مفيش JavaScript interfaces** لأسباب أمان. كمان الواجهة اللي بتخلي التطبيق يمسك زر الملف بنفسه (`runOpenPanelWith`) موجودة على الماك مش على الآيفون. فالأفضل نسيب WebKit يعمل شغله، وده اللي بيحصل.

---

## مشاركة من تطبيقات تانية (Share Extension)

**مش موجودة في 1.1.0.** مشكلة مش كسل: الـ Share Extension هدف (target) تاني في نفس المشروع، ومحتاج **App Group** (مساحة مشتركة بين التطبيق والإضافة) و**فريق توقيع** ومعرّفات تسجيل على حساب Apple. وده كله مش موجود هنا، وأي محاولة من غير اختبار على ماك كانت هتكسر البناء.

الخطة لما يبقى فيه حساب مطوّر وماك (الخطوة الجاية):
1. App Group باسم `group.net.makt00b.chat`.
2. هدف Share Extension بياخد النص/اللينك ويحطه في الـ App Group.
3. التطبيق يقرا الملف ويفتح `makt00b://share` ويدخّله في خانة الكتابة في الصفحة.
4. تسجيل الـ App Group في developer.apple.com للـ bundle ids الاتنين.

---

## الأمان في التطبيق

- التطبيق بيفتح **دومين واحد بس** جوه نفسه: `chat.makt00b.workers.dev`. أي لينك تاني (أو `mailto:` / `tel:`) بيتفتح برا التطبيق في Safari.
- مفيش واجهات JavaScript مكشوفة للصفحة.
- مفيش وصول لملفات الجهاز، مفيش محتوى مختلط (mixed content)، مفيش اتصال غير مشفّر (http).
- بيانات تسجيل الدخول بتتحفظ في مخزن الويب الافتراضي بتاع iOS، فالدخول بيفضل بعد ما تقفل التطبيق.
- `ITSAppUsesNonExemptEncryption = false` — التطبيق مش بيعمل تشفير خاص بيه، بيستخدم HTTPS بس.

---

## لو حصلت مشكلة

ابعتلي:
- **لو البناء فشل**: نص الخطأ من Xcode (الجزء الأحمر)، آخر 30 سطر كفاية. مفيهوش أسرار.
- **لو التطبيق فتح صفحة بيضا**: اسم الآيفون وإصدار iOS، وإيه اللي ظهر.
- **لو الرقم على الأيقونة مش بيظهر**: هل الصفحة فيها رسايل خاصة غير مقروءة وقت التجربة، وهل الإشعارات مسموحة للتطبيق في الإعدادات.

---

## English summary

Makt00b iOS 1.1.0 — an Xcode project (Swift + UIKit + WKWebView) that shows `https://chat.makt00b.workers.dev/chat.html` and opens every other link outside the app.

- Bundle id `net.makt00b.chat`, minimum iOS 15.0, app name Makt00b.
- New in 1.1.0: native offline screen with a Retry button (on load failure and on HTTP 5xx), unread count on the app icon, a local notification while the app is open, a shipped `Info.plist`, and a ready `Makt00b.xcodeproj` alongside the XcodeGen `project.yml`.
- **Not built and not run on a Mac or an iPhone.** The Swift was never seen by a compiler; the plists and the project file were parsed and checked structurally only. Expect the possibility of a first-build error, and send it back verbatim.
- Background notifications are impossible without APNs and a paid Apple developer account. Neither exists today.
- Share Extension is documented as a next step: it needs an App Group and a signing team.
- Signing: set your Team in Signing & Capabilities (or fill `DEVELOPMENT_TEAM`). Never send certificates, passwords or your Apple ID anywhere.
