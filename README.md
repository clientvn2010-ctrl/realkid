# RealKid Hub — Blox Fruits (Complete Standalone Edition)

Script Roblox Blox Fruits hoàn chỉnh, tự đóng gói hoàn toàn (`main.lua`) với thư viện giao diện nội bộ `RealKid.UI`, không phụ thuộc link tải UI bên thứ ba và không chứa mã xác thực/telemetry ngoài.

## Loadstring

Dán trực tiếp vào executor Roblox Blox Fruits:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/clientvn2010-ctrl/realkid/refs/heads/main/main.lua"))()
```

## Tính năng chính (11 Tabs)

1. **Shop**: Mua Fighting Styles, Swords, Guns, Haki/Soru/Geppo, Reroll Race, Reset Stats.
2. **Status And Server**: Theo dõi Moon Phase, Mirage, Prehistoric, Frozen Dimension, Leviathan, Tyrant Eyes, Katakuri/Cake Prince, Elite Hunter, trình duyệt server & hop thông minh.
3. **LocalPlayer**: Auto Stats, Noclip ổn định theo `Stepped`, Floating Stop Tween, Open Inventory Viewer có thanh tìm kiếm (`RealKidInventoryGui`), Auto Translate UI (EN/VI), dịch chuyển Đảo/NPC theo từng Sea.
4. **Setting Farm**: Chọn vũ khí, Fast Attack / SuperTrial, Kill Aura (hỗ trợ giới hạn Raid & Volcano + `Time Delay Kill`), DragonStorm aura, Auto Buso/Obs/V3/V4, Teleport Y khi máu thấp, né skill mob, cấu hình Tyrant Vases (`Use Cannon to Break Vases`).
5. **Hold and Select Skill**: Chọn phím chiêu và thời gian giữ chiêu riêng cho Melee, Sword, Gun, Blox Fruit.
6. **Farming**: Điều phối farm ưu tiên (Material, Aura, Bones, Katakuri, Tyrant of the Skies, Level Farm thông minh) + chuỗi **Auto Secret Quest (17 Bonus Moments)** kèm bảo vệ không ăn nhầm trái hiếm (`Auto Eat Fruit To Do Quest`).
7. **Stack Farming**: Farm Chest, Berry, Bone, Factory, Pirate Raid, Elite Hunter, Rip Indra, Darkbeard, Cake Prince/Dough King, Observation V2.
8. **Items And Quests**: Auto Saber, Yama, Tushita, CDK, TTK, Auto Yoru Mini, Soul Guitar, Auto Sharkman Master, Dojo Trainer, Dragon Hunter, Auto Rip Commander, Auto Destroy IDK, Ghoul/Cyborg, Rainbow Haki, nâng cấp Blacksmith & farm Mastery 600.
9. **Raid And Fruit**: Auto Raid / Multi Raid / Awaken, Law Raid, Dungeon, Sniper Fruit, Random Gacha, Auto Store Fruit.
10. **Sea And Race V4**: Mirage Island, Pull Lever, Ancient Clock, Trial V4 & Draco V4, Kitsune Island & Soul Ember, Prehistoric Island & Volcano/Egg, Multi Find Leviathan, Shoot Heart Leviathan, Sea Beasts, Shipwright & Fishing.
11. **Misc And Players**: Sự kiện Seasonal (Present, Celestial, Halloween & Great Pumpkin), Player Follow/Spectate/Teleport, ESP toàn diện, Black Screen AFK, Auto Rejoin khi mất kết nối.

## Cấu hình & Vận hành

- File config tự động lưu theo tài khoản tại: `RealKidHub/<PlayerName>-BloxFruit.json`.
- Re-execute an toàn qua `__REALKID_CLEANUP`: tự dọn GUI, vòng lặp và kết nối cũ trước khi khởi tạo phiên bản mới.
- Hỗ trợ fallback tương thích cho `table.clone`, `table.clear`, `task` khi chạy ở môi trường thiếu global chuẩn Luau.

## Hướng dẫn đẩy lên GitHub

Nếu máy chưa cài Git / GitHub CLI, cài `Git.Git` và `GitHub.cli` rồi đẩy file `main.lua`, `README.md`, `.gitignore` lên repo công khai của bạn:

```powershell
cd "c:\Users\HAIPHONG\Downloads\scr"
git init -b main
git add main.lua README.md .gitignore
git commit -m "Release complete standalone RealKid Hub Blox Fruits script"
git remote add origin https://github.com/<USER>/<REPO>.git
git push -u origin main
```
