# مغامرات آدم · Adam's Summit

لعبة قفز ثنائية الأبعاد للعائلة: اجمع النجوم واصعد إلى قمة المرحلة.

## إصدار 0.8.31

**[تنزيل APK للهاتف وAndroid TV](https://github.com/linkq8/adam-summit/releases/download/v0.8.31/adam-summit-android.apk)** · [الإصدار التجريبي وملف التحقق](https://github.com/linkq8/adam-summit/releases/tag/v0.8.31)

- يقف آدم بأزيائه الأربعة في قائمة الاختيار والتتويج. تتناوب قفزتان بين المراحل، لكل منهما ثمانية إطارات من الاستعداد إلى الهبوط.
- على التلفزيون، يتنافس لاعبان إلى أربعة في بطولة من ثلاث مراحل لكل عالم، مع ترتيب تراكمي ومهلة عشر ثوانٍ بعد وصول أول لاعب.
- في سباق المفاجآت، تزداد فرص حصول المتأخرين على المساعدات، وتتحول الأداة الهجومية إلى درع في آخر ٥٪ من المسار.
- ست نجوم في كل مرحلة مغامرة. تساعد الريشة والفقاعة والصاروخ في الصعود، وتظهر عقبات الجليد والرياح والأرضيات المتلاشية على مسارات جانبية بدءًا من العالم الثاني.
- تحسين استجابة الحركة والكاميرا وتوقيت العرض في اللعب الجماعي. تُحفظ أفضل أوقات المراحل حسب السرعة والصعوبة.

لتشغيل اختبار البطولة ثم قياس أداء أربعة لاعبين لمدة ١٥ دقيقة على جهاز بشاشة، شغّل الأمرين من مجلد المشروع.

```sh
godot --headless --path . --script tests/test_world_cup.gd -- --test
godot --path . --script tests/benchmark_cup.gd -- --test --seconds=900
```

## إصدار 0.8.30

**[تنزيل APK للهاتف وAndroid TV](https://github.com/linkq8/adam-summit/releases/download/v0.8.30/adam-summit-android.apk)** · [الإصدار التجريبي وملف التحقق](https://github.com/linkq8/adam-summit/releases/tag/v0.8.30)

- يبدأ آدم القفزة بدفع القدمين، ثم يرفع ذراعًا وركبة واحدة ويمدّ ساقيه استعدادًا للهبوط.
- يتحرّك الرأس من الرقبة مع ميل الكتفين. تظل نقطة الهبوط بين القدمين عند تغيير الاتجاه.
- تتكيّف الحركة مع الزنبرك والأرضيات المرتفعة وسرعة اللعب في الأزياء الأربعة، في المغامرة والصعود اللامتناهي واللعب الجماعي.
- بقيت سرعة القفز ومداه وحدود الهبوط والتقدّم المحفوظ كما هي.

## إصدار 0.8.29

**[تنزيل APK للهاتف وAndroid TV](https://github.com/linkq8/adam-summit/releases/download/v0.8.29/adam-summit-android.apk)** · [الإصدار التجريبي وملف التحقق](https://github.com/linkq8/adam-summit/releases/tag/v0.8.29)

- تتشارك الأزياء الأربعة رسم الوجه نفسه في الوقوف. أثناء القفز يلتفت آدم بنظره في اتجاه الحركة.
- تعرض أزرار الاختيار ملابس الطيّار والمتسابق والكشّاف ورائد الفضاء وإكسسواراتهم. وتعرض المعاينة آدم كاملًا بالزي والحقيبة المختارين.
- يظهر رمز الزي المختار في اختصار الأزياء وفي خيارات كل لاعب على التلفاز.
- بقيت مواضع الهبوط وسرعة اللعب والتقدّم المحفوظ كما هي.

## إصدار 0.8.28

**[تنزيل APK للهاتف وAndroid TV](https://github.com/linkq8/adam-summit/releases/download/v0.8.28/adam-summit-android.apk)** · [الإصدار التجريبي وملف التحقق](https://github.com/linkq8/adam-summit/releases/tag/v0.8.28)

- يظهر آدم بأربعة أزياء مختلفة في القوائم والقفز والهبوط والاحتفال. للطيّار وشاح، وللمتسابق سماعات، وللكشّاف بوصلة وساعة، ولرائد الفضاء لوحة تحكّم.
- تعرض خزانة الملابس صور الأزياء وثلاثة ألوان للحقيبة يمكن اختيارها مباشرة. احتفظنا بمكافآت النجوم والتقدم المحفوظ.
- على الهاتف والتابلت، اضغط «العب» من الرئيسية. يظهر دليل مختصر في المرة الأولى. عند وجود جولة محفوظة بنفس المرحلة والسرعة والصعوبة يظهر «تابع اللعب».
- لتبديل الطور والصعوبة والسرعة اضغط صورة الطور. في الصعود اللانهائي يختفي اختيار المرحلة.
- على التلفاز اختر اللعب الفردي أو الجماعي. يمكن تخصيص الزي والحقيبة لكل لاعب في السباق مع لاعبين إلى أربعة.

تستعمل القوائم واللعبة الرسومات الأربع نفسها. لكل زي تسعة إطارات، منها سبعة للقفزة والهبوط. يمكن تجربة الأزياء الأربعة في اللعب الجماعي. في اللعب الفردي يبدأ الطيّار والمتسابق متاحين ويُفتح الكشّاف عند 45 نجمة ورائد الفضاء عند 120 نجمة.

## إصدار 0.8.27

**[تنزيل APK للهاتف وAndroid TV](https://github.com/linkq8/adam-summit/releases/download/v0.8.27/adam-summit-android.apk)** · [الإصدار التجريبي وملف التحقق](https://github.com/linkq8/adam-summit/releases/tag/v0.8.27)

- شاشة رئيسية جديدة تحت ضوء القمر، مع شعار عربي مرسوم وخلفيتين للهاتف والتلفاز.
- زر واحد يفتح تجهيز اللعب الفردي. على التلفاز يمكن أيضًا اختيار اللعب الجماعي وتحديد عدد اللاعبين من اثنين إلى أربعة.
- تجمع شاشة التجهيز طريقة اللعب والمرحلة واللبس والسرعة. يظهر اختيار الصعوبة في شاشة طريقة اللعب، وتعرض الشاشة صورة كل طور أثناء التنقّل بالريموت قبل التأكيد.
- تعرض خريطة السماء الجزر الخمس ومراحلها. يمكن معاينة ألوان الملابس والحقائب قبل اعتمادها ومعرفة عدد النجوم المتبقية لفتحها.
- تعرض شاشة اللاعبين زر الانضمام باليد وتفصل بين الأدوات لكل لاعب. شمل التجديد الإعدادات والتحكّم ودليل اللعب والتوقّف والنتائج.

[تفاصيل القوائم والاختبارات والأداء](docs/menus-0827.md) · [ملفات الرسوم وأوامر توليدها](design/LUNA-0827.json)

## إصدار 0.8.26

**[تنزيل APK للهاتف وAndroid TV](https://github.com/linkq8/adam-summit/releases/download/v0.8.26/adam-summit-android.apk)** · [الإصدار التجريبي وملف التحقق](https://github.com/linkq8/adam-summit/releases/tag/v0.8.26)

- يقفز آدم فوق منصّة زهور تحت شعار عربي مرسوم. تتبع النجوم والظل حركته، ويتوقف العرض عند اختيار المؤثرات الخفيفة.
- للهاتف خلفية عمودية وللتلفاز خلفية عريضة. يفتح زر اللعب الذهبي شاشة التجهيز، وتبقى المساعدة والإعدادات في متناولك.
- تجمع شاشة العوالم صورة كل عالم ومراحله الثلاث. يوضّح القفل المراحل المغلقة وتدلّ علامة الصح على المرحلة المختارة.
- تظهر خيارات كل لاعب مع شخصيته ولبسه وأداة تحكّمه. زر التأكيد أسفل اللاعبين الأربعة، وتظهر تعليمات الريموت على خلفية داكنة.

[تفاصيل الاختبارات وقياس الأداء](docs/performance-0826.md) · [ملفات الرسوم وأوامر توليدها](design/SUMMIT-0826.json)

## إصدار 0.8.25

**[تنزيل APK للهاتف وAndroid TV](https://github.com/linkq8/adam-summit/releases/download/v0.8.25/adam-summit-android.apk)** · [الإصدار التجريبي وملف التحقق](https://github.com/linkq8/adam-summit/releases/tag/v0.8.25)

- حذاء مجنّح يزيد السرعة الجانبية ٢٥٪ لأربع ثوانٍ، وتاج يضاعف النجوم لست ثوانٍ. المدد محسوبة بسرعة اللعب العادية. في الصعود اللانهائي يظهر الحذاء وتبقى النقاط حسب الارتفاع.
- كرة شوكية تتحرّك على الأرضية وسحابة تنبّهك قبل البرق. انتظر اللحظة المناسبة أو اختر الأرضية الجانبية الدائمة. يحميك الدرع من إصابة واحدة.
- يستجيب السحب بدقة أعلى عند السرعات الكبيرة. يظهر مؤشر الهبوط على الهاتف والتلفاز، وتبقى مكافآت كل لاعب مستقلة في السباق.
- أضفنا شارات مرسومة ومسارات ضوء عند الانطلاق، ومؤثرات مختلفة للعوالم الخمسة، وجدّدنا شاشة البداية ودليل اللعب.

نجحت ٢٩ مجموعة اختبارات، وشملت المراحل الـ١٥ بالصعوبات الثلاث. في القياس المحلي لأربعة لاعبين على M1 Pro بدقة 1080p انخفض زمن الإطار الوسيط من ٢٫٨٠ إلى ٢٫٣٧ مللي ثانية بالسرعة العادية. اختبار أجهزة التلفاز الفعلية ما زال مطلوبًا. [تفاصيل القياس](docs/performance-0825.md)

## إصدار 0.8.24

**[تنزيل APK للهاتف وAndroid TV](https://github.com/linkq8/adam-summit/releases/download/v0.8.24/adam-summit-android.apk)** · [الإصدار التجريبي وملف التحقق](https://github.com/linkq8/adam-summit/releases/tag/v0.8.24)

- تتحرك شخصية آدم بسبع وضعيات للقفزة. ضُبط موضع الرأس في الهواء لكل لباس، وتستقر القدمان على سطح الأرضية عند الهبوط. يتحرك الزنبرك عند الضغط وتتناثر الشظايا عند انكسار الأرضية.
- يظهر سهم أحمر فوق الأرضيات التي تسقط فورًا. مؤشر الهبوط على الهاتف يتجاهلها ويراعي المسارات الجانبية. يظهر رصيد النجوم والزهور وتقدّم كل لاعب في شريط مستقل.
- تعرض اللعبة خلفية العالم الحالي بنسبها الأصلية. تتشارك المسارات في الصورة، وتُحدّث الأرضيات المتحركة والمتضررة عند الحاجة. احتفظنا بسرعة القفز والمسافات وقواعد السباق والصعود اللانهائي.

في اختبار محلي على Mac بمعالج M1 Pro، انخفض زمن الإطار الوسيط في سباق أربعة لاعبين بدقة 1080p عند سرعة 200٪ من 8.28 إلى 4.78 مللي ثانية. اختبرنا الحبر والدرع والمغناطيس معًا. تتطلب أجهزة التلفاز قياسًا مستقلًا. [تفاصيل الاختبارات](docs/performance-0824.md)

## إصدار 0.8.23

**[تحميل APK للإصدار 0.8.23](https://github.com/linkq8/adam-summit/releases/download/v0.8.23/adam-summit-android.apk)** — إصدار تجريبي للهاتف وAndroid TV، مع ملف SHA256SUMS في [صفحة الإصدار](https://github.com/linkq8/adam-summit/releases/tag/v0.8.23).

أُعيد بناء الرئيسية والتجهيز والاختيارات والإعدادات حول واجهة كرتونية واضحة: اختر لاعبًا واحدًا أو اللعب الجماعي، ثم الطور واللبس والمرحلة والسرعة قبل البدء. تظهر الألبسة الأربعة الجديدة لآدم في القائمة واللعب، بسبعة فريمات للقفزة وتسجيل موضع القدمين.

الصعود اللانهائي يستخدم الآن قفزة المراحل نفسها وارتفاعات متنوعة. أسهم الريموت تحرّك اللاعب الفردي حتى عند وجود إعداد سابق ليد التحكم؛ الرجوع يفتح الاستراحة أثناء اللعب ويعود للشاشة السابقة في القوائم. توجد حماية من وصول ضغطة Android مرتين. الرجوع من الرئيسية وحدها يغلق اللعبة طبيعيًا.

اختبارات المراحل الـ45، سقوط اللانهائي، الريموت، الحفظ، السرعات 80–200% والتجهيز نجحت. تمت مراجعة الواجهة على الهاتف الصغير وiPad والتلفاز. قياس محلي على M1 Pro بدقة 1080p لأربعة لاعبين مع الحبر و200% سجل p95=11.4ms، وليس ضمانًا لأداء Shield الفعلي. التفاصيل: [قرار التصميم والمراجع](design/MENU-0823.md).

## إصدار 0.8.22

دمج الرسومات الكرتونية الجديدة: أرضيات رفيعة للعوالم الخمسة مع أشكال مستقلة للأرضيات الصغيرة والمتشققة والتي تتحمل هبوطين والمنهارة فورًا، وزنبرك عمودي وفخاخ ومساعدات ومخلوقات ونجوم وعلامات قمة متناسقة. رُبط سطح كل رسمة بموضع الهبوط الفعلي، وبقيت الفيزياء والسرعة والمراحل والملابس كما هي. الرسومات تُرسم من أطلسين صغيرين بشفافية حقيقية، دون تشغيل shader إزالة اللون على الأرضيات. تفاصيل التحقق والأداء في `design/THIN-ART-0822.md`.

**[تحميل النسخة التجريبية 0.8.21](https://github.com/linkq8/adam-summit/releases/tag/v0.8.21)**

- خمسة عوالم، ثلاث مراحل لكل عالم، وثلاثة مستويات صعوبة.
- الهواتف والأجهزة اللوحية: لاعب واحد وتحريك بالسحب بالإصبع.
- التلفاز: من لاعب إلى أربعة لاعبين، سباق أو تعاون أو «سباق المفاجآت»، مع متابعة المراحل والعوالم.
- كل مرحلة من المراحل الـ15 تضم 120 صفًا من الأرضيات، مع توزيع مستقل ومسارات جانبية واختلاف الارتفاعات والعقبات بين مراحل العالم.
- زنبرك رأسي يحسب قفزته حسب المرحلة ويتجاوز منصة على الأقل، مع مستنقعات وفخاخ لاصقة وتأخير اصطدام محسوب.
- في «سباق المفاجآت» لكل لاعب صناديق مستقلة وأداة واحدة: درع، حبر، لاصق، قفزتان مضاعفتان، أو إخفاء الخصم مؤقتًا.
- اختيار مستقل للملابس والحقائب، وقائمة مصوّرة للعوالم.
- القوائم تعمل بأزرار الاتجاه والعصا؛ الزر السفلي للاختيار والزر الأيمن للرجوع. يمكن تخصيص ريموت واحد للاعب واحد واستخدام أيدي التحكم للبقية.
- اللعب الجماعي: ضبط تلقائي للدقة يستهدف 60 FPS، بدقة داخلية حتى 1080p وتنخفض إلى 900p أو 720p عند الضغط. اللاعب الواحد يحتفظ بخيارات دقة التلفاز السابقة.

![القائمة الرئيسية](docs/0814-tv-home.png)
![العوالم](docs/08-tv-worlds.png)
![اختيار اللاعبين](docs/073-tv-players.png)
![أربعة لاعبين](docs/four-tv-07.png)

## الجديد في 0.8.21

تعميم حجم آدم والقفزة والأرضيات الصغيرة وطول المرحلة الأولى على جميع العوالم. لكل مرحلة توزيع مختلف، و47–68 أرضية جانبية. الطين والأرضيات التي تسقط اللاعب لها بدائل دائمة؛ لا توضع هذه الفخاخ في مكان بلا مخرج. المقتنيات والصناديق موزعة على الطول الجديد، والرحلات القديمة تنتقل إلى نقطة آمنة دون عقوبة سقوط إضافية.

اجتازت جميع المراحل والصعوبات اختبار الصعود عبر الأرضيات الدائمة بعد إزالة الأرضيات القابلة للكسر، واختبارات أربعة لاعبين والزنابر والطين والسرعات حتى 200٪. شكل المرحلة الأولى والوضع غير المتناهي وفيزياؤهما مطابقان للإصدار السابق. [تفاصيل التحقق](docs/course-rollout-0821.md).

![الغابة لأربعة لاعبين](docs/0821-tv-forest.png)

## الجديد في 0.8.20

تحسين إضافي بعد ملاحظة ضعف الأداء على NVIDIA Shield: فحص الأرضيات القريبة من الشاشة فقط بدل المرور على المرحلة كاملة كل إطار، مع الحفاظ على ظهور المسارات الجانبية والأرضيات المنهارة وإعادة تهيئة الصفوف عند انتقال المرحلة أو تمدد الوضع غير المتناهي. الدوائر تستخدم قناعًا صغيرًا مشتركًا، والأقواس تحتفظ بهندستها وتُنقل بعمليات مصفوفات أصلية بدل إعادة بناء مئات النقاط في كل إطار. الرسومات والفيزياء ومساحة اللعب والأدوات باقية.

في مقارنة محلية بأربعة لاعبين عند 1080p، انخفضت كلفة تحديث المشاهد للمرحلة الأولى من **1.112 إلى 0.503 ms**، وتجهيز رسمها من **3.360 إلى 1.791 ms**. زمن الإطار الوسيط انخفض من **9.501 إلى 7.656 ms**، ومع ضغط الأسلحة بسرعة 200٪ من **11.370 إلى 9.539 ms**. هذه قياسات Mac M1 Pro وليست قياسات Shield؛ بعض إطارات الضغط ما زالت تتجاوز 16.7 ms، ولا يوجد تأكيد لثبات 60 FPS على التلفاز الفعلي. انظر [تقرير 0.8.20](docs/performance-0820.md).

## الجديد في 0.8.19

تحسين أداء اللعب الجماعي: تجميع رسم الأرضيات والعلامات والمؤثرات، وحفظ الأجزاء الثابتة، وفصل الحبر عن وميض السلاح حتى لا يعاد بناؤه مع كل إطار. بقيت الرسومات والقفز والهبوط وتوزيع الأرضيات كما هي. اجتازت المحاكاة مقارنة مطابقة مع الإصدار السابق عبر **104,580 خطوة** في 45 حالة مرحلة وصعوبة وثلاث حالات للطور غير المتناهي.

الأولوية الآن لاستهداف **60 FPS**: دقة داخلية قصوى 1080p للعب الجماعي حتى لو كانت الشاشة 4K، مع خفض تلقائي إلى 900p ثم 720p عند التأخر المستمر. يتغير رسم اللاعبين معًا، دون تعديل الفيزياء أو مساحة اللعب. لا ترتفع الدقة خلال السباق كي لا تتذبذب، ولا تغيّر وقفة قصيرة أو تحميل عابر الجودة. يمكن إظهار FPS والدقة وزمن الإطار من إعدادات التلفاز، باستخدام يد التحكم.

على **Mac M1 Pro، Godot Compatibility، 1080p** انخفضت أوامر رسم المرحلة الأولى لأربعة لاعبين من **824 إلى 84**، وزمن الإطار الوسيط من **23.8 إلى 11.6 ms**. هذه نتيجة محلية؛ بعض الإطارات واختبار الضغط ما زالت تتجاوز ميزانية 16.7 ms، ولا تؤكد ثبات 60 FPS على Shield أو TV Stick. التفاصيل وحدود القياس في [تقرير الأداء](docs/performance-0819.md).

ملف Android الجديد يستخدم قالب **Release** مع الإبقاء على شهادة التوقيع التجريبية السابقة لتوافق التحديث. نسخة iOS المحلية تستخدم Release أيضًا، وتبقى شهادة التطوير وملفاتها خارج المستودع والإصدار العام.

![اللعب لأربعة لاعبين](docs/0819-tv-four.png)
![إعدادات الأداء داخل اللعبة](docs/0819-tv-performance-settings.png)

## الجديد في 0.8.18

إعادة توزيع المرحلة الأولى: أزيل تكرار المسارين على شكل S، واستُبدل بتوزيع ثابت غير متكرر على عرض الساحة، بمسافات مقيدة بمدى القفزة. أصبح طول المرحلة مستقلًا: **120 صفًا و63 أرضية جانبية** بدل 52 صفًا و49 أرضية جانبية. لا تُضاف أرضية جانبية إلى كل صف، لتبقى الخيارات واضحة وتتفاوت طرق الصعود. بقية المراحل والوضع غير المتناهي يحتفظان بطولهما وهندستهما وفيزيائهما السابقة.

زمن الاختبار الآلي عند سرعة 100٪ نحو **25–32 ثانية** بحسب اختيار الأرضيات والصعوبة، مقارنة بنحو 9–20 ثانية في التخطيط السابق. هذه نتيجة اختبارات توجيه آلية وليست وعدًا بزمن اللاعبين الفعلي. لا يمكن بلوغ القمة بالتوقف في عمود ثابت. القفزة وحجم آدم وخيارات السرعة حتى 200٪ باقية كما في الإصدار السابق.

الطين والأرضيات التي تختفي من أول هبوط تظهر فقط حيث يوجد بديل جانبي دائم. المساعدات والزهور والصناديق موزعة عبر الجزء المضاف أيضًا. تتناسب نسبة التقدم والقمة والحفظ مع الطول الفعلي، وتحتفظ الرحلات القديمة بنسبة التقدم والمقتنيات دون إضافة عقوبة سقوط. يعاد استخدام صور الأرضيات عند الانتقال إلى مرحلة أقصر، مع إخفاء الصور الزائدة.

![الجزء العلوي من التوزيع الجديد](docs/0818-phone-upper-course.png)
![التوزيع الجديد لأربعة لاعبين](docs/0818-tv-four-course.png)

نجحت اختبارات المسار الأساسي والجانبي، والصعود بعد إزالة جميع الأرضيات المنهارة، ومخارج الطين والزنبرك، والسرعات، والحفظ والكاميرا والواجهة، وظهور الأرضيات بعد الصف 52 لأربعة لاعبين والانتقال إلى المرحلة التالية. قورنت هندسة وحركة 42 حالة من المراحل الأخرى بالنسخة السابقة. Android وiOS يحملان رقم البناء 34؛ ملف iOS التطويري يبقى محليًا.

## الجديد في 0.8.17

ضبط تجريبي للمرحلة الأولى فقط مستند إلى نسب مرجع القفز: آدم أصغر 20٪ مع الحفاظ على تناسبه، وأرضيات رئيسية بعرض 16–18٪ من الشاشة وجانبية 10–12٪. الارتفاع بين صفوف الأرضيات يتنوع من 7–11٪ من عرض شاشة الهاتف. يوجد 52 صفًا و49 أرضية جانبية، ومسار ينتقل بين الجانبين بحيث لا يمكن بلوغ القمة دون توجيه اللاعب.

القفزة العادية عند سرعة 100٪ تصل إلى نحو 2.6 مرة طول آدم، بزمن صعود نصف ثانية. يمكن اختيار أرضيات أعلى لتجاوز صفوف واختصار الطريق، مع بدائل دائمة للأرضيات التي تختفي عند الهبوط ومخارج جانبية وشرائط جافة للطين. حساب الزنبرك يراعي القفزة الجديدة وخطوة المحاكاة الفعلية، ويختار هبوطًا مفيدًا بدل زيادة زمن التحليق بلا تقدم؛ حتى قرب القمة يختصر زمن الوصول. ما زالت السرعات من 80٪ إلى 200٪ متاحة.

الكاميرا تحتفظ بمساحة إضافية أسفل الشخصية لرؤية الأرضيات أثناء النزول، وتظل فريمات الحركة السبعة متناسبة مع إيقاع القفزة. تُستعاد الرحلة القديمة في المرحلة الأولى عند أرضية آمنة دون زيادة عدد السقطات. هندسة وفيزياء المراحل الأخرى والوضع غير المتناهي لم تتغير؛ قورنت هندسة وحركة 42 حالة مرحلة/صعوبة بالنسخة السابقة.

![المرحلة الأولى بعد ضبط النسب](docs/0817-phone-course.png)
![المرحلة الأولى لأربعة لاعبين](docs/0817-tv-four-course.png)

نجحت اختبارات المسارين، والتوقف في أعمدة ثابتة، ومخارج الطين، واختفاء الأرضيات، والزنبرك قرب منتصف المرحلة والقمة، والحفظ والكاميرا والواجهة والسرعات وأربعة لاعبين. تمت مراجعة العرض محليًا على أبعاد الهاتف والتلفاز. نسختا Android وiOS تحملان رقم البناء 33؛ حزمة iOS تطويرية محلية ولا تُنشر على GitHub. أداء Shield وTV Stick والتوجيه اليدوي على الأجهزة الفعلية ما زال بحاجة إلى اختبار.

## الجديد في 0.8.16

مساحة الحركة أعرض بنحو 21٪: 680 بدل 560 وحدة. الأرضيات العادية أصغر 16٪، والجانبية أصغر 12٪، مع أرضيات جانبية إضافية في كل المراحل وخيارات إضافية في الصعود اللا نهائي. عرض اللاعب الواحد على التلفاز أكبر، والفواصل بين اللاعبين أصغر. تبقى نقطة الانطلاق والقمة ونقاط الحفظ مريحة للهبوط.

خمس سرعات من الإعدادات أو تجهيز طريقة اللعب: **80٪، 100٪، 120٪، 150٪، 200٪**. نفس الإيقاع للجميع، ويُطبق عند بدء المرحلة. المحاكاة بخطوات ثابتة 60Hz، فتسارع الحركة لا يغيّر مسافة القفزة أو دقة اصطدام الأرضيات. تُستكمل الرحلات القديمة بأمان من نقطة الحفظ، أو آخر أرضية في الوضع المساعد، دون احتساب سقوط إضافي بسبب تحديث التخطيط.

![المساحة الأعرض على الهاتف](docs/0816-phone-course.png)
![مسارات لاعبين على التلفاز](docs/0816-tv-course.png)
![اختيار السرعة حتى 200٪](docs/0816-tv-speed.png)

نجحت اختبارات الصعود والمسارات البديلة للمراحل الخمس عشرة والصعوبات الثلاث، ومخارج الطين والأرضيات المنهارة والزنبرك، والسرعات حتى 200٪، وسباق أربعة لاعبين والحفظ والواجهة. تمت مراجعة شكل الهاتف والتلفاز محليًا. قياس أربعة مشاهد على Mac M1 Pro: p95 نحو 10.7ms للإطار؛ أداء Shield وTV Stick يحتاج قياسًا على الجهاز الفعلي.

## الجديد في 0.8.15

ثلاث سرعات للعبة بالكامل: **هادئة 80٪، عادية 100٪، وسريعة 120٪**. الاختيار من الإعدادات أو من تجهيز اللعب ← طريقة اللعب. تبقى العادية هي الافتراضية، والاختيار محفوظ، وتُطبّق السرعة عند بدء المرحلة أو المحاولة التالية لجميع لاعبي التلفاز بالتساوي.

القفزة تحافظ على ارتفاعها وهندسة هبوطها؛ المحاكاة تستعمل خطوة ثابتة، ويتغير إيقاع مرور الوقت والحركة والعقبات. يبقى العدّ التنازلي والصوت والتنقّل بالسرعة المعتادة. الوقت المعروض هو الوقت الفعلي أثناء اللعب، والرحلة المحفوظة تستعيد سرعتها الأصلية. الحفظ القديم يستعمل السرعة العادية.

![خيارات السرعة](docs/0815-tv-speed.png)
![السرعة ضمن طريقة اللعب](docs/0815-tv-modes.png)
![إعدادات الهاتف](docs/0815-phone-settings.png)

نجحت اختبارات السرعة وتكافؤ المسارات لأربعة لاعبين، واختبارات الصعود عند السرعة الهادئة والسريعة في كل عالم وكل صعوبة، والحفظ والكاميرا والواجهة ويد التحكم وتسلسل القوائم ومتابعة العوالم والصعود غير المتناهي. سقف العرض يبقى 60 FPS؛ هذا ليس قياس أداء على جهاز تلفاز فعلي. لم تتغير هندسة المراحل أو مستويات الصعوبة.

## الجديد في 0.8.14

تصحيح تموضع الكتابات داخل اللافتات: العنوان والوصف في وسط المساحة الفاتحة، والأيقونة في مساحة مستقلة على اليمين. أصبحت خيارات التجهيز أعلى قليلًا لتتسع للسطرين دون الاقتراب من الخشب، مع هوامش متناسبة للأزرار الكبيرة والصغيرة وترتيب متكيف على الهاتف والتابلت والتلفاز.

![الكتابات المتوسطة في الرئيسية](docs/0814-tv-home.png)
![تجهيز الهاتف بعد تصحيح المحاذاة](docs/0814-phone-setup.png)
![تجهيز لاعبين](docs/0814-tv-setup.png)

نجحت اختبارات محاذاة الكتابات وحدودها وفصلها عن الأيقونة، والواجهة وتسلسل القوائم ويد التحكم. جرت مراجعة لقطات محلية لأحجام الهاتف والتابلت والتلفاز. لم تتغير الرسومات الأصلية أو فيزياء اللعب والمراحل.

## الجديد في 0.8.13

عنوان «مغامرات آدم» مصمم ككتابة عربية مرسومة، مع 48 عبارة مرسومة لأزرار الرئيسية والتجهيز والأطوار والصعوبة وعناوين العوالم والقوائم وشاشات النهاية. الألوان الخضراء الداكنة والحواف الذهبية تناسب لافتات المغامرة. تبقى الشروحات الصغيرة والأرقام والحالات المتغيرة نصوصًا واضحة، وتُحفظ أسماء الأزرار العربية للتنقل وإمكانية الوصول.

![العنوان والخيارات المرسومة](docs/0813-tv-home.png)
![كتابات التجهيز](docs/0813-phone-setup.png)

الرسومات تستخدم أربع صور شفافة مشتركة، مع مناطق عرض محفوظة وmipmaps، دون قص أو تحليل للصور أثناء اللعب. نجحت اختبارات الكتابات وحدودها وتمرير الإدخال والواجهة وتسلسل القوائم ويد التحكم، وفحص حواف مناطق الصور. لم تتغير فيزياء اللعب أو هندسة المراحل.

## الجديد في 0.8.12

رسومات خاصة للقوائم مولّدة بالصور: لافتات خشب وورق بحواف طبيعية وأوراق خضراء، لون ذهبي للبدء والاختيار، لفافات ورقية للقوائم الداخلية، وأزرار صغيرة محفورة لاختيار الأعداد والصعوبة. النصوص العربية تبقى نصوصًا داخل اللعبة، مع مسافات تحميها من حواف الخشب. يبقى ترتيب اختيار اللاعبين ثم تجهيز اللبس والمرحلة وطريقة اللعب كما في 0.8.11.

![الرئيسية برسومات اللافتات](docs/0812-tv-home.png)
![تجهيز الهاتف](docs/0812-phone-setup.png)
![طريقة اللعب](docs/0812-tv-modes.png)

نجحت اختبارات الواجهة وتسلسل القوائم ويد التحكم. تمت مراجعة شكل القوائم على الهاتف والتابلت والتلفاز محليًا. الصور ثابتة ومشتركة، مع ترشيح mipmaps؛ لا توجد معالجة صور لكل إطار. قياس الأداء على التلفاز الفعلي يبقى اختبارًا على الجهاز.

## الجديد في 0.8.11

الرئيسية على التلفاز فيها أربعة خيارات فقط: **لاعب واحد، لاعبان، الإعدادات، وكيف ألعب**. اختيار عدد اللاعبين يفتح شاشة مستقلة لتجهيز **اللبس، المرحلة، وطريقة اللعب** ثم **ابدأ اللعب**. يرجع كل اختيار إلى التجهيز مع بقاء الخيارات المحددة. اللاعب الثالث والرابع متاحان داخل التجهيز الجماعي. على الهاتف والتابلت تبقى اللعبة للاعب واحد.

طريقة اللعب تضم مغامرة المراحل أو الصعود اللا نهائي للفردي، والسباق أو التعاون أو سباق المفاجآت للجماعي، مع اختيار الصعوبة. شرح «كيف ألعب» يرجع للرئيسية عند إغلاقه. زر الرجوع في اليد والريموت وAndroid يتبع ترتيب القوائم.

![الرئيسية الجديدة](docs/0811-tv-home.png)
![تجهيز لاعبين](docs/0811-tv-setup.png)
![تجهيز اللعب على الهاتف](docs/0811-phone-setup.png)

نجحت اختبارات تسلسل القوائم والواجهة ويد التحكم ومتابعة عوالم التلفاز والصعود اللا نهائي. روجعت لقطات محلية لأحجام الهاتف والتابلت والتلفاز؛ سلوك اللعب وفيزياؤه لم يتغيرا في هذا الإصدار.

## الجديد في 0.8.10

شاشة بداية أوضح مع آدم على أرضية من اللعبة، ومعاينة العالم المختار وأيقونات للأزرار. الميلان والسحب جاهزان بإعدادات متوازنة في التثبيت الجديد، ويتوسّط الميلان تلقائيًا عند بدء اللعب واستئنافه. داخل إعدادات اللعبة توجد خيارات اختيارية لطريقة التحكم وحساسية الميلان والسحب وعكس الميلان واستعادة التحكم الافتراضي. الاختيارات المحفوظة سابقًا تبقى محفوظة.

![البداية على الهاتف](docs/0810-phone-home.png)
![البداية على التلفاز](docs/0810-tv-home.png)

تحققت اختبارات القوائم والتنقّل بيد التحكم وحفظ الخيارات وأولوية السحب. تمت مراجعة لقطات محلية للهاتف والتابلت والتلفاز؛ قياس استجابة حساسات الهواتف والأداء على أجهزة التلفاز الفعلية يبقى اختبارًا على الجهاز.

## التحديث من داخل اللعبة

ثبّت الإصدار 0.7.0 يدويًا مرة واحدة، ثم اختر **الإعدادات ← تحديث اللعبة عبر GitHub** للتحديثات التالية.

على Android، تتحقق اللعبة من إصدارات المستودع العامة (بما فيها النسخ التجريبية)، وتنزّل APK عند اختيارك، وتتحقق من بصمة SHA-256، ثم تفتح مثبّت Android. قد يطلب النظام السماح للتطبيق بتثبيت التحديثات. يلزم الاحتفاظ بمفتاح توقيع Android نفسه في الإصدارات اللاحقة.

على macOS تُفتح صفحة التنزيل. ملف iOS العام غير موقّع ويحتاج توقيع Apple قبل التثبيت؛ لا يوجد تثبيت مباشر لتحديثات GitHub على iPhone أو توزيع TestFlight في هذا المشروع.

اللعبة محلية دون حسابات أو إعلانات أو تحليلات. يُستخدم الإنترنت فقط عندما تطلب التحقق من التحديثات أو تنزيلها.

## Build from source

Use Godot 4.7.2 and matching export templates. Open `project.godot`, then run the main scene. Desktop TV preview:

```sh
godot --path . -- --tv
```

For Android, install the Android build template and SDK/JDK, then run `python3 scripts/prepare_android.py` before exporting. The script includes TV detection and the native APK installer/FileProvider bridge. Configure local signing keys in Godot; none are included here. Export macOS using its preset. For iOS, set your own Apple team, export the Xcode project and sign using your own provisioning. The macOS build is not notarized.

## Validation and device limits

Simulation, feature, surprise-mode, UI, controller-menu and four-player progression tests passed. Live GitHub metadata retrieval and APK download/hash verification passed. The native Android installer opened and completed an update on an emulator. The 0.8.0 desktop four-view benchmark measured 162.6 µs median scene-update CPU time, 187 median draw calls and 5.875 ms uncapped frame p95. These are desktop measurements, not Shield or Xiaomi hardware results. See [benchmark method and limits](design/PERFORMANCE-071.md).

Android requires OpenGL ES 3.0. The original GLES2-only Full HD Mi TV Stick is unsupported. Newer Xiaomi sticks, Shield, individual Xbox/PlayStation/Nintendo controller models, foldables and physical 4K TV performance still require hardware validation. Android may expose a lower-resolution app surface than the television's panel resolution.

```sh
godot --headless --editor --path . --import
godot --headless --path . --script tests/test_race.gd
godot --headless --path . --script tests/test_features.gd
godot --headless --path . --script tests/test_surprise.gd
godot --headless --path . --script tests/test_ui.gd -- --test
godot --headless --path . --script tests/test_controller_menu.gd -- --test
godot --headless --path . --script tests/test_four_updates.gd -- --test
```

`tests/test_update_download.gd` additionally downloads an APK from GitHub to verify the complete download/hash path. Test scripts using `--test` use separate save storage. See [TV design and validation notes](docs/TV-070.md).

## Design and assets

Version 0.7.3 adds four newly drawn Adam outfits with five animation poses each, registered feet and hat anchors, and a dedicated character shader. See [character art and validation](design/CHARACTERS-073.md).

The 0.7.1 menus use original painterly camp and island artwork, Lalezar Arabic headings and Vazirmatn body text, informed by [Mobbin references](https://mobbin.com/screens/2656db04-1eb5-4568-9e7d-132256423855). See [design rationale](DESIGN.md) and [generated-art prompts](design/ART-080.md). No gameplay features were added in this refinement. The original reference photograph, personal files and signing profiles are excluded. Font licensing is in `assets/FONT-LICENSE.txt` and `assets/fonts/*OFL.txt`.

Version 0.7.4 redraws the jump, descent and landing as focused adventure movement. [Details](design/ADVENTURE-074.md).

Version 0.7.5 uses seven compact jump poses plus idle/victory, with feet kept under the body for clearer landings. [Details](design/JUMP-075.md).

Version 0.7.6 restores Adam’s natural likeness across all four outfits, retains the approved seven-phase jump, aligns the sole midpoint when facing either direction, and removes hats. [Art and validation](design/IDENTITY-V8.md).

Version 0.8.0 extends every stage from 34 to 52 jumps and gives each three-stage world distinct pacing. Springs use a stage-specific launch profile; mud, sticky traps and creatures delay the next launch without altering descent speed. TV adds «سباق المفاجآت» for two to four players. Independent boxes provide a six-second one-hit shield, 1.8-second seeded ink splats covering about 40% of the playfield, a 0.4-second sticky delay, two boosted jumps, or a 1.2-second invisibility penalty. Attacks target the nearest racer ahead, do not stack, and boxes end well before the summit.

Version 0.8.1 replaces the fixed edge ink with seeded organic splats distributed randomly across the playfield at about 40% coverage. A new hand-painted transparent atlas supplies the chest, shield, ink, sticky trap, spring and invisibility art. Pickup/use/hit pulses, visible shield and delay states, slim HUD progress rails, held-item icons and subtle world-colored atmosphere complete the visual pass. Reduced-effects mode keeps a cheaper contour variant.


Version 0.8.2 redraws the spring upright and calculates a useful two- or three-platform target for every stage. Raised gold alternate routes use unequal spacing and widths; double chevrons mark only routes verified to save time. The touch item action is sized for iOS/Android and appears only when a multiplayer surprise race has a valid opponent.

Version 0.8.3 removes the fixed 540×960 phone window override and uses the physical iOS/Android display aspect with expand scaling. Tall phones and foldables now fill the complete screen while safe-area insets continue to protect the Dynamic Island, camera area and home indicator.

Version 0.8.4 makes the single-player phone playfield edge-to-edge and removes the second differently cropped background that formed a visible rectangle inside the screen. TV split-screen panels keep independent backgrounds.


## Version 0.8.5

- A more compact phone HUD exposes more of the stage.
- The movement guide fades out during normal play and returns briefly when useful.
- A subtle landing marker helps phone players judge where a descending jump will land.
- Gameplay physics, scoring, and TV multiplayer behavior are unchanged.


## Version 0.8.6

Stage 1-1 now has smaller main platforms, a wider range of jump heights, and more than twenty additional route surfaces. Mud can be skirted on its clear edge or bypassed on a raised side route. Seven new coral platforms break on first contact, and every one has a permanent green alternative so the climb cannot become a dead end. These geometry changes apply only to the first stage.


## Version 0.8.7

Stage 1-1 has smaller landings and a wider range of jump heights. Three violet platforms collapse on contact without launching the player; each has a safe green bypass. A new solo Endless Climb gradually narrows and raises the platforms as the player ascends. Falling ends the run immediately, with a local best score based on maximum height.


## Version 0.8.8

Stage 1-1 and Endless Climb now use smaller platforms and greater variation in jump heights. The playfield camera zooms out by 10% on phone and TV so players can see more of the climb; touch steering compensates for the new scale. Safe routes remain available around every immediate-collapse platform.


## Version 0.8.9

Phone Settings now offer optional tilt steering with a recenter button. Gravity supplies the stable angle, a gyroscope reading helps responsiveness, and finger dragging remains available. Landings across the adventure and Endless Climb are smaller, while mandatory steering gates remain reachable. Every adventure mud trap has clear landing edges and a permanent raised bypass; endless mud also offers both ways around it.
