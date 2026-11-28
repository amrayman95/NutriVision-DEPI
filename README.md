# NutriVision — مساعد التغذية الذكي بالذكاء الاصطناعي

تطبيق Flutter متكامل لإدارة السعرات الحرارية والماكروز (بروتين، كارب، دهون)، تحليل الوجبات بالذكاء الاصطناعي، قراءة الباركود، قاعدة بيانات الأكلات المصرية، اليوميات الأوفلاين، البدائل الصحية، والرسوم البيانية وتصدير تقارير PDF.

## تقسيم العمل على فريق التطوير (Clean Architecture + Cubit)

| العضو | الموديول | المسار في المشروع |
| :--- | :--- | :--- |
| **عبدالله** | Module 1: Core Architecture, Auth & TDEE Engine | `lib/core/` و `lib/features/auth_tdee/` |
| **عمرو** | Module 2: AI Meal Vision & Barcode Scanner | `lib/features/ai_scanner/` |
| **شهد** | Module 3: Egyptian Food Database & Dynamic Gram Calculator | `lib/features/food_database/` |
| **خلود** | Module 4: Daily Diary, Meal Logging & Offline Sync | `lib/features/daily_diary/` |
| **مصطفى** | Module 5: Smart Alternatives & Macro-Fit Engine | `lib/features/smart_alternatives/` |
| **مروان** | Module 6: Dashboard, Analytics & PDF Reports | `lib/features/dashboard_analytics/` |

## المزامنة والقاعدة السحابية (Firebase)
التطبيق مربوط بمشروع Firebase **`depi-6bb94`** مع:
- **Firebase Authentication**: تسجيل الدخول بالبريد الإلكتروني وكلمة المرور أو بحساب **Google (Gmail)**.
- **Cloud Firestore + Hive (Offline-First)**: حفظ اليوميات، ملف المستخدم، الوجبات المجمعة، وتاريخ الوزن محلياً في Hive مع المزامنة اللحظية مع Firestore تحت `users/{uid}` وقواعد أمان في `firestore.rules`.

## تشغيل التطبيق
```bash
flutter pub get
flutter run --dart-define=GEMINI_API_KEY=YOUR_API_KEY
```
*(في حال عدم تمرير مفتاح API، سيعمل المسح الذكي للوجبات في وضع المعاينة التجريبي تلقائياً، وقارئ الباركود يتصل مباشرة بـ OpenFoodFacts).*

## الاختبارات والتحليل الثابت
```bash
flutter analyze
flutter test
```
