# Hesperis Məxfilik Siyasəti

_Son yenilənmə: 11 dekabr 2026_

Hesperis astrologiya, taro, gündəlik və özünüdərk üçün mobil tətbiqdir. Bu siyasət tətbiqin hansı məlumatlardan, niyə istifadə etdiyini, bu məlumatları başqa kimin gördüyünü və onları necə silə biləcəyinizi izah edir.

Əlaqə: **abdurahmanliali2@gmail.com**

## 1. Qısa xülasə

- Hesperis-dən hesabsız istifadə edə bilərsiniz. Apple və ya Google ilə daxil olmaq könüllüdür.
- **Gündəliyiniz telefonunuzdan kənara çıxmır.** Biz onu heç vaxt almırıq.
- Daxil etdiyiniz doğum məlumatlarını saxlayırıq, çünki tətbiq xəritənizi hesablamaq üçün onlara ehtiyac duyur.
- Yuxu yalnız onu yozmaq üçün toxunduğunuz zaman süni intellektimizə göndərilir və sonra biz onu saxlamırıq.
- Tətbiq könüllü videolar göstərdiyi üçün pulsuzdur (Google AdMob). iPhone-da reklamlar yalnız izləməyə icazə versəniz fərdiləşdirilir.
- Hesabınızı və bütün məlumatlarınızı istənilən vaxt **Tənzimləmələr → Hesabı sil** bölməsində silə bilərsiniz.

## 2. Nələri toplayırıq və niyə

| Məlumat | Niyə | Harada saxlanılır |
|---|---|---|
| Təsadüfi hesab ID-si və quraşdırma ID-si | Hesabınızı yaratmaq və sizi daxil olmuş vəziyyətdə saxlamaq üçün | Serverimiz |
| Ad, doğum tarixi, doğum vaxtı (könüllü), doğum yeri və onun koordinatları, saat qurşağı | Natal xəritənizi, gündəlik bürcünüzü və tranzitləri hesablamaq üçün | Serverimiz |
| Onboarding zamanı seçdiyiniz maraqlar və münasibət statusu | Yozumları sizə daha uyğun etmək üçün | Serverimiz |
| E-poçt və Apple/Google hesab ID-si (yalnız daxil olsanız) | Hesabınızı başqa cihazda bərpa etmək üçün | Serverimiz |
| Taro fallar: çəkilən kartlar, yayılma və yazdığınız sual (könüllü) | Fal tarixçənizi və yozumunu göstərmək üçün | Serverimiz |
| Bildiriş tokeni və bildiriş tənzimləmələri | Aktivləşdirdiyiniz xatırlatmaları göndərmək üçün | Serverimiz, Google Firebase |
| Yuxu mətni (yalnız "AI ilə yoz" düyməsinə toxunduğunuz zaman) | Yozumu yazmaq üçün | Anthropic-ə (Claude) göndərilir, bizdə **saxlanılmır** |
| Gündəlik, Shadow work və vizyon lövhəsi qeydləri | — | **Yalnız cihazınızda** |
| Qəza hesabatları (cihaz modeli, OS versiyası, xəta təfərrüatları; ad və ya e-poçt yoxdur) | Xətaları tapıb düzəltmək üçün | Sentry |
| Reklam ID-si (yalnız icazə versəniz), reklamlarla qarşılıqlı əlaqə | Reklamları göstərmək və onlar üçün ödəniş almaq üçün | Google AdMob |

Məlumatlarınızı satmırıq. Gündəliyinizdən, yuxularınızdan və fallarınızdan reklam məqsədilə istifadə etmirik.

## 3. Bizim üçün məlumat emal edən xidmətlər

- **Contabo GmbH**: serverimizi və verilənlər bazamızı yerləşdirir.
- **Anthropic API (Claude)**: süni intellekt yozumlarını yazır. O, xəritənizdəki mövqeləri, çəkilən kartları, sualınızı və ya yuxu mətninizi alır. Adınızı və ya e-poçtunuzu almır.
- **Google AdMob və onun User Messaging Platform xidməti**: mükafatlı videolar və razılıq. Bax: [Google-un məxfilik siyasəti](https://policies.google.com/privacy) və [Google tərəfdaş tətbiqlərdən məlumatlardan necə istifadə edir](https://policies.google.com/technologies/partner-sites).
- **Google Firebase Cloud Messaging və Apple Push Notification service**: bildirişləri çatdırır.
- **Sentry**: qəza hesabatları.
- **Apple və Google ilə daxil olma**: yalnız daxil olmağı seçsəniz.

## 4. Reklamlar, izləmə və razılıq

- Videolar yalnız fal açmaq üçün "Video izlə" düyməsinə toxunduğunuz zaman göstərilir.
- Aİ/İƏİ, Birləşmiş Krallıq və İsveçrədə tətbiq əvvəlcə razılıq istəyir (Google-un razılıq forması).
- iPhone-da tətbiq izləmək üçün icazə istəyir (App Tracking Transparency). "Ask App Not to Track" ("Tətbiqdən izləməməyi xahiş et") seçsəniz, yenə də reklam görəcəksiniz, lakin onlar fərdiləşdirilməyəcək.
- Reklam bitdikdə Google serverimizə videonun izlənildiyini bildirir. O, yalnız bizim təsadüfi hesab ID-mizi və fal ID-sini göndərir.

## 5. Məlumatları nə qədər saxlayırıq

Məlumatlarınızı hesabınız mövcud olduğu müddətdə saxlayırıq.

Hesabınızı sildikdə profilinizi, fallarınızı, daxil olma əlaqələrini, bildiriş tokenlərini və tənzimləmələrinizi verilənlər bazamızdan dərhal silirik. Apple ilə daxil olma halında tətbiqin Apple ID-nizdəki girişini də ləğv edirik.


## 6. Sizin hüquqlarınız

Profilinizi tətbiqdə görə və dəyişə, hər şeyi isə **Tənzimləmələr → Hesabı sil** bölməsində silə bilərsiniz.

Bizə e-poçt göndərərək həmçinin aşağıdakıları tələb edə bilərsiniz:

- məlumatlarınızın surətini almaq,
- onları düzəltmək,
- onları silmək və ya
- emalına etiraz etmək.

30 gün ərzində cavab veririk. Aİ və ya Birləşmiş Krallıqda yaşayırsınızsa, yerli məlumatların mühafizəsi orqanına da şikayət verə bilərsiniz.

## 7. Uşaqlar

Hesperis 13 yaşdan kiçik uşaqlar üçün nəzərdə tutulmayıb (İƏİ-də 16 yaşdan kiçik). Onların məlumatlarını bilərəkdən toplamırıq. Uşağın tətbiqdən istifadə etdiyini düşünürsünüzsə, bizimlə əlaqə saxlayın, hesabı siləcəyik.

## 8. Təhlükəsizlik

Bütün trafik şifrələnir (HTTPS). Serverə giriş məhdudlaşdırılıb. Daxil olma tokenlərinin müddəti bitir və onlar yenilənir.

## 9. Dəyişikliklər

Bu siyasət əhəmiyyətli şəkildə dəyişərsə, yuxarıdakı tarixi yeniləyəcək və bunu tətbiqdə sizə bildirəcəyik.
