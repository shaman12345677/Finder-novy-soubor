# Nový soubor ve Finderu

Aplikace vytvoří prázdný `.txt` soubor ve složce otevřené ve Finderu. Když název existuje, přidá se číslo.

## Instalace na Mac

Instalace i aktualizace jdou přes **Seznam Aplikací**. Launcher stáhne veřejné vydání z GitHubu a aplikaci dá do složky **Aplikace**.

Ruční instalace:

1. Otevři `Nový soubor ve Finderu.dmg`.
2. Přetáhni aplikaci do složky **Aplikace**.
3. Spusť **Nový soubor ve Finderu**.
4. Klepni na **Zapnout rozšíření** a zapni **Nový soubor ve Finderu**.
5. Pokud se macOS zeptá, povol aplikaci ovládat Finder.
6. Ve Finderu klikni pravým tlačítkem na pozadí složky a zvol **Nový soubor**, nebo stiskni **Control-Option-Command-N**.

Na Ploše, v Dokumentech a v iCloud Drive použij zkratku **Control-Option-Command-N**, **pravé tlačítko → Služby → Nový soubor**, nebo ve Finderu **Zobrazení → Přizpůsobit panel nástrojů** a přetáhni tlačítko **Nový soubor**.

Aplikace je podepsaná Developer ID a notarizovaná, takže ji lze nainstalovat i na jiném Macu.

## Odinstalace

Odinstaluj aplikaci v **Seznamu Aplikací**. Launcher ji ukončí, vypne rozšíření Finderu, smaže zkratku **Control-Option-Command-N** a aplikaci přesune do Koše.

Ruční odinstalace:

1. Spusť `Contents/Resources/launcher-uninstall.sh` z balíčku aplikace.
2. Přesuň aplikaci ze složky **Aplikace** do Koše.
3. Vysuň instalační disk **Nový soubor ve Finderu**, pokud je ještě připojený.

Po odinstalaci zmizí položka **Nový soubor** i zkratka **Control-Option-Command-N**. Hláška, že aplikaci nelze nalézt, se už nemá ukazovat.

## Sestavení

```bash
./Build/release.sh
```

Výstup je v `/tmp/FinderNovySoubor-dist`.
