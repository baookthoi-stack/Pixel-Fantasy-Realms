# Pixel Fantasy Realms v0.1

Game sinh tồn động vật Fantasy voxel cho Roblox.

## Chạy
- `rojo build default.project.json -o PixelFantasyRealms.rbxlx` rồi mở bằng Roblox Studio (Rojo 7.8.1), nhấn Play.
- Hoặc `rojo serve` và kết nối plugin Rojo trong Studio.

## Điều khiển
| Hành động | PC | Mobile |
|---|---|---|
| Đánh | Chuột trái / E | Đánh |
| Kỹ năng | R | Kỹ năng |
| Chạy | Giữ Shift | Chạy (bật/tắt) |
| Ăn / Uống | Q / F | Ăn / Uống |
| Đổi loài | C | Loài |

## Luật chơi
- Săn thú lấy Thịt và Tinh hoa; đủ Tinh hoa sẽ tự tiến hoá (Cấp 1 đến 5).
- Đói hoặc Khát về 0 thì mất máu. Uống ở 2 Hồ Ma Thuật.
- Chết mất một nửa Thịt; giữ cấp và Tinh hoa.
- Chưa có PvP và chưa lưu dữ liệu giữa các lần vào game.

## Kiểm tra
`python tools/validate_project.py` và `python -m unittest discover -s tests/static`
