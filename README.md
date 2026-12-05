# مشاهير العرب VIP — MA PRODUCTION
مشروع Flutter تجريبي مع إعداد بناء سحابي. الأخبار العامة من WordPress؛ باقي الخدمات محاكاة محلية فقط.
## البناء
ارفع محتويات المجلد إلى مستودع Git خاص بإشراف بالغ مسؤول، ثم اربطه بـ Codemagic واختر workflow من codemagic.yaml. راجع توفر نوع الجهاز في حسابك قبل البناء. لا ترفع كلمات مرور أو مفاتيح توقيع.
- Android preview: APK debug للتجربة، وليس للنشر.
- iOS preview: Runner.app غير موقع، غير قابل للتثبيت على iPhone. يتطلب توقيع Apple وتكوين التوزيع لإنتاج IPA.
- محلياً: بعد تثبيت Flutter وأدوات النظام، شغّل bash scripts/prepare.sh ثم flutter build apk --debug. بناء iOS يحتاج macOS وXcode.
لم يتم تشغيل Flutter أو البناء السحابي هنا. إعدادات البناء تحتاج اختباراً. الحسابات والدفع والبث والإدارة الحقيقية غير مفعلة.


للرفع من الهاتف: ارفع ملف MA_Production_Corrected.zip وملف codemagic.yaml الخارجي معاً إلى جذر المستودع.
