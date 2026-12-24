# MA Production — استمرار الخدمة (V2.2.11)

## ما يعمل الآن
- GitHub Pages هو الموقع الحالي. لا يتغير تسجيل دخول Firebase أو صلاحيات الأعضاء.
- إعادة محاولة المشاهدة على نفس الغرفة عند انقطاعها (4 محاولات متباعدة، قابلة للإلغاء). لا تُفتح كاميرا المشاهد.
- خادما STUN. هذا لا يغني عن TURN على الشبكات المقيدة.

## تفعيل TURN على Cloudflare (ليس مفعلاً تلقائياً)
1. أنشئ حساب Cloudflare ومفتاح Realtime TURN. تحقق من تسعير نقل البيانات وحدود الإنفاق أولاً.
2. من مجلد `relay/`، استخدم Wrangler 4.36+ وسجّل الدخول بحسابك. اختَر أرقام Rate Limit namespace غير مستخدمة بالحساب. عدّل `ALLOWED_ORIGINS` لتضم أصول المواقع المملوكة (بدون مسار). أبقِ Firebase project ID مطابقاً للمشروع الحالي.
3. ضع `TURN_KEY_ID` و`TURN_KEY_API_TOKEN` و`FIREBASE_WEB_API_KEY` من إعدادات مشروعك عبر `npx wrangler secret put NAME` (استبدل NAME باسم كل قيمة). لا تضع مفتاح TURN في GitHub أو في واجهة Flutter، ولا تشاركه في المحادثة.
4. نفّذ `npx wrangler deploy` داخل `relay/`. عنوان الخدمة هو عنوان Worker المنتهي بـ `/turn`.
5. في GitHub → Settings → Secrets and variables → Actions → Variables، أضف `LIVE_TURN_ENDPOINT` بعنوان HTTPS الكامل للـ Worker مع `/turn`. أعد تشغيل بناء GitHub Pages.
6. افحص أن رسالة الصفحة تقول «السيرفر الاحتياطي متاح». اختبر مضيفاً ومشاهداً موثّقين على شبكتين مختلفتين؛ أعد الاختبار على شبكة تقيد UDP. فشل Firebase يعني أن المصادقة والإشارات قد تتعطل حتى وإن نجح TURN.
7. مفاتيح TURN للمتصفح تنتهي بعد 4 ساعات. لا تسجّل القيم أو تحفظها في قاعدة البيانات. قيود الطلبات تقريبية لكل مستخدم/IP؛ راقب استهلاك Cloudflare. هذا الإصدار التجريبي مخصص لمضيف ومشاهد واحد؛ قبل بث طويل أو توسع كبير يلزم تجديد الاعتماد أثناء الجلسة، حصة إنفاق محكمة، وتخطيط سعة.

## استضافة احتياطية مستقلة
- شغّل Actions → Build and optionally publish backup site → Run workflow (main). يبني ملفاً مستقلاً للجذر باسم `ma-production-standalone-web` يمكن نشره على مضيف HTTPS مستقل.
- إذا اخترت Cloudflare Pages، أنشئ مشروع Direct Upload بفرع إنتاج `main`. في GitHub Actions Variables ضع `CLOUDFLARE_ACCOUNT_ID` و`BACKUP_PAGES_PROJECT`، وأضف API token محدود الصلاحيات (Cloudflare Pages Edit للحساب المطلوب) في Actions Secrets باسم `CLOUDFLARE_PAGES_API_TOKEN`. عندها ينشر التحديث على الموقع الثاني تلقائياً بعد كل push إلى main.
- أضف نطاق الاستضافة في Firebase Authentication → Settings → Authorized domains إذا كانت طريقة تسجيل الدخول تتطلب ذلك، وفي `ALLOWED_ORIGINS` على Worker. لا تغيّر مشروع Firebase، ولا توسّع Firestore Rules.
- نطاق خاص اختياري يملكه صاحب التطبيق. اضبط HTTPS واعتمد نطاقاً منفصلاً للنسخة الاحتياطية إذا كانت متاحة. لا يمكن الانتقال تلقائياً من موقع محجوب بالكامل؛ شارك العنوان الاحتياطي المستقل مع الأعضاء قبل حدوث المشكلة.
- لا ضمان لتوفر الخدمة في كل دولة. اختبر فعلياً من الدول المستهدفة والتزم بالمتطلبات المحلية؛ قد يتطلب تعطل Firebase بنية مصادقة وإشارات مختلفة.

## اختبارات
`node --test relay/worker.test.mjs` يختبر الحالات باستخدام طلبات وهمية، ولا يثبت اتصال TURN حقيقياً.
GitHub Actions يبني Flutter دون نشر لفرع الإصلاح. تحقق من التشغيل الحقيقي قبل الإعلان عن توفر البث.
