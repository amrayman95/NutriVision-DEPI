# دليل رفع المشروع على GitHub وتعاون التيم (خطوة بخطوة)

المشروع ده متقسم بحيث كل شخص في التيم ليه فولدرو المستقل جوه `lib/features/`.

---

## 1) خطوات عمرو (مرة واحدة لرفع المشروع على GitHub لأول مرة)

افتح الـ Terminal جوه فولدر المشروع `C:\Users\amray\.gemini\antigravity\scratch\nutrivision` واكتب الأوامر دي بالترتيب:

```powershell
git commit -m "feat: complete NutriVision unified 6-module Flutter app"
git push -u origin main
```
*(لو فتحلك نافذة تسجيل دخول GitHub في المتصفح، اضغط **Sign in with your browser** ووافق — بعدها الكود هيترفع على `https://github.com/amrayman95/NutriVision-DEPI` فوراً).*

---

## 2) خطوات باقي التيم (عبدالله، شهد، خلود، مصطفى، مروان)

1. اقبل الـ Invitation اللي وصلتك على إيميلك من GitHub.
2. افتح Terminal في أي مكان فاضي على جهازك واسحب المشروع:
   ```bash
   git clone https://github.com/amrayman95/NutriVision-DEPI.git
   cd NutriVision-DEPI
   flutter pub get
   ```
3. اعمل **Branch** باسمك عشان يظهر شغلك وتعديلك باسمك قدام البشمهندس:
   * عبدالله: `git checkout -b feature/abdallah-auth-tdee`
   * شهد: `git checkout -b feature/shahd-food-db`
   * خلود: `git checkout -b feature/khlood-daily-diary`
   * مصطفى: `git checkout -b feature/mostafa-smart-alternatives`
   * مروان: `git checkout -b feature/marwan-dashboard-analytics`
4. عدّل أو أضف لمستك جوه فولدرو الخاص في `lib/features/...` فقط، وبعدين ارفع الفرع بتاعك:
   ```bash
   git add .
   git commit -m "feat: update my module"
   git push -u origin HEAD
   ```
5. من صفحة الـ Repo على GitHub اضغط **Compare & pull request** ثم **Merge pull request** عشان يدخل جوه `main`.
