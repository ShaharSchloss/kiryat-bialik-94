# Kiryat Bialik '94

בדיקת היתכנות: משחק תלת-ממד ב-Godot שרץ בדפדפן של הטלפון (אנדרואיד ואייפון), סביב אורט ביאליק.

**שלב נוכחי: Greybox.** הפריסה מומצאת ואינה מבוססת עדיין על מפה אמיתית. כל הגאומטריה והטקסטורות נוצרות בקוד.

## מה יש בסצנה
- הליכה וריצה, ג'ויסטיק מגע בצד שמאל, גרירה בצד ימין לסיבוב המצלמה
- רכב אחד: כניסה, נהיגה, בלם יד, יציאה
- רדיו ברכב: קטע רוק מקורי שנוצר בקוד, או קובץ שמע מהטלפון של השחקן (נשאר במכשיר, לא מועלה)
- מבנה בית ספר, שיכונים על עמודים, רחוב, שילוט בעברית

## מפה אמיתית מ-OpenStreetMap
כשקיים `game/map/area.json`, המשחק בונה ממנו את הכבישים והמבנים (Blockout) במקום ה-Greybox המומצא.
מייצאים אזור מ-openstreetmap.org (כפתור Export) וממירים:
```bash
python3 tools/osm_to_map.py map.osm --radius 250
python3 tools/test_osm_to_map.py   # בדיקה על עיירה מומצאת
```
גובה מבנה ללא תג ב-OSM הוא הערכה. נתוני המפה: © OpenStreetMap contributors, ברישיון [ODbL](https://www.openstreetmap.org/copyright).

## בנייה (Godot 4.7.2, ללא עורך)
```bash
GODOT=/path/to/godot tools/build_web.sh   # output: build/web/
```

## בדיקה אוטומטית (מגע מדומה וצילומי מסך)
```bash
godot --path game -s tests/smoke.gd -- /tmp/shots
```
