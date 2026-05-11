# Excel_Fayllar/ — DİQQƏT

> ⚠ **Bu qovluqdakı aylıq Excel fayllar GitHub-a getməməlidir.**
> Onlar **şəxsi maaş və işçi məlumatlarını** ehtiva edir.

## Qaydalar

- **Yalnız** `Excel_Fayllar/Numuneler/` qovluğu repo-ya commit olunur (boş şablonlar)
- Aylıq qovluqlar (`Yanvar/`, `Fevral/`, `Mart/`, …) `.gitignore` ilə bloklanıb
- **`git add -f` ilə məcburi əlavə ETMƏYİN** — bu qaydanın qırılma yolu kimi yaranıb

## Əgər səhvən commit etmisinizsə

1. Repo-nu dərhal **private** edin (əgər public-dirsə): `gh repo edit --visibility private`
2. Commit-i geri al: `git rm --cached Excel_Fayllar/<Ay>/*.xlsx && git commit`
3. Tarixdən tam sil: `git filter-repo --path-glob 'Excel_Fayllar/<Ay>/*' --invert-paths`
4. Force-push: `git push --force`
5. **Məlumatı sızmış kimi qiymətləndirin** — push edildiyi müddətdə kimsə klonlamış ola bilər

## Tarixdə nə baş verdi

`214bd1d` (Initial commit, 2026-05-05) ilə Yanvar/Fevral/Mart/Aprel ay fayllarının
tam dəsti repo-ya getmişdi. `e7b8b90` (2026-05-07) ilə filter-repo + force-push
ilə tarixdən təmizləndi və repo private edildi. Bu sənəd həmin səhvin
təkrarlanmaması üçündür.
