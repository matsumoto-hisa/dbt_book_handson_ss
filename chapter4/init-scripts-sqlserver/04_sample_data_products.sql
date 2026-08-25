-- このファイルは tools/pg_to_tsql_data.py が
-- PostgreSQL 版 init-scripts の同名ファイルから自動生成したものです。
-- 手で編集せず、元ファイルを直してから再生成してください。

/*
EC サイト「ZakkaMall」サンプルデータ - 商品データ
*/

USE dbt_demo;
GO

-- product: 48 行
SET IDENTITY_INSERT zakka_mall.[product] ON;
GO
DECLARE @base_product BIGINT = (SELECT ISNULL(MAX([product_id]), 0) FROM zakka_mall.[product]);
INSERT INTO zakka_mall.[product] ([product_id], [product_name], [product_code], [sku], [category_id], [supplier_id], [unit_price], [description], [specifications]) VALUES
(@base_product + 1, N'MacBook Air 13インチ M2チップ', N'MBA-M2-13-256', N'APPLE-MBA-M2-256GB', 16, 1, 148800.00, N'Apple M2チップ搭載の軽量ノートパソコン', N'{"brand": "Apple", "model": "MacBook Air", "cpu": "M2", "memory": "8GB", "storage": "256GB SSD", "display": "13.6インチ", "weight": "1.24kg", "warranty_years": 1}'),
(@base_product + 2, N'ThinkPad X1 Carbon Gen 11', N'TP-X1C-G11-512', N'LENOVO-X1C-G11-512GB', 16, 1, 198000.00, N'ビジネス向け軽量高性能ノートパソコン', N'{"brand": "Lenovo", "model": "ThinkPad X1 Carbon", "cpu": "Intel Core i7-1365U", "memory": "16GB", "storage": "512GB SSD", "display": "14インチ", "weight": "1.12kg", "warranty_years": 3}'),
(@base_product + 3, N'Surface Laptop 5', N'SF-LP5-13-256', N'MS-SURFACE-LP5-256GB', 16, 6, 139800.00, N'Microsoft Surface Laptop 第5世代', N'{"brand": "Microsoft", "model": "Surface Laptop 5", "cpu": "Intel Core i5-1235U", "memory": "8GB", "storage": "256GB SSD", "display": "13.5インチ", "weight": "1.29kg", "warranty_years": 1}'),
(@base_product + 4, N'VAIO FE14', N'VAIO-FE14-512', N'VAIO-FE14-512GB', 16, 1, 89800.00, N'VAIO製軽量ビジネスノートパソコン', N'{"brand": "VAIO", "model": "FE14", "cpu": "Intel Core i5-1235U", "memory": "8GB", "storage": "512GB SSD", "display": "14インチ", "weight": "1.25kg", "warranty_years": 1}'),
(@base_product + 5, N'iPhone 15 Pro 128GB', N'IP15P-128-TI', N'APPLE-IP15P-128GB-TI', 7, 1, 159800.00, N'iPhone 15 Pro チタニウム 128GB', N'{"brand": "Apple", "model": "iPhone 15 Pro", "storage": "128GB", "color": "チタニウム", "display": "6.1インチ", "camera": "48MP", "warranty_years": 1}'),
(@base_product + 6, N'Galaxy S24 Ultra 256GB', N'GS24U-256-BK', N'SAMSUNG-GS24U-256GB', 7, 6, 189800.00, N'Samsung Galaxy S24 Ultra 256GB', N'{"brand": "Samsung", "model": "Galaxy S24 Ultra", "storage": "256GB", "color": "ブラック", "display": "6.8インチ", "camera": "200MP", "warranty_years": 1}'),
(@base_product + 7, N'Pixel 8 Pro 128GB', N'PX8P-128-WH', N'GOOGLE-PX8P-128GB', 7, 6, 128000.00, N'Google Pixel 8 Pro 128GB', N'{"brand": "Google", "model": "Pixel 8 Pro", "storage": "128GB", "color": "ホワイト", "display": "6.7インチ", "camera": "50MP", "warranty_years": 1}'),
(@base_product + 8, N'ビジネススーツ ネイビー', N'SUIT-NV-M-L', N'MENS-SUIT-NAVY-L', 10, 2, 39800.00, N'フォーマルビジネススーツ ネイビー Lサイズ', N'{"brand": "ZAKKA", "category": "スーツ", "color": "ネイビー", "size": "L", "material": "ウール100%", "season": "オールシーズン"}'),
(@base_product + 9, N'カジュアルシャツ 白', N'SHIRT-WH-M-M', N'MENS-SHIRT-WHITE-M', 10, 2, 4980.00, N'コットンカジュアルシャツ 白 Mサイズ', N'{"brand": "ZAKKA", "category": "シャツ", "color": "白", "size": "M", "material": "コットン100%", "sleeve": "長袖"}'),
(@base_product + 10, N'デニムパンツ インディゴ', N'JEANS-IN-M-32', N'MENS-JEANS-INDIGO-32', 10, 2, 8900.00, N'ストレートデニムパンツ インディゴ 32インチ', N'{"brand": "ZAKKA", "category": "パンツ", "color": "インディゴ", "size": "32", "material": "デニム", "fit": "ストレート"}'),
(@base_product + 11, N'ワンピース フローラル', N'DRESS-FL-W-M', N'WOMENS-DRESS-FLORAL-M', 11, 2, 12800.00, N'フローラル柄ワンピース Mサイズ', N'{"brand": "ZAKKA", "category": "ワンピース", "pattern": "フローラル", "size": "M", "material": "ポリエステル", "season": "春夏"}'),
(@base_product + 12, N'ニットセーター ベージュ', N'KNIT-BG-W-S', N'WOMENS-KNIT-BEIGE-S', 11, 7, 6800.00, N'カシミヤ混ニットセーター ベージュ Sサイズ', N'{"brand": "ASIA", "category": "ニット", "color": "ベージュ", "size": "S", "material": "カシミヤ30%・ウール70%", "season": "秋冬"}'),
(@base_product + 13, N'スカート プリーツ', N'SKIRT-PL-W-M', N'WOMENS-SKIRT-PLEATS-M', 11, 2, 7900.00, N'プリーツスカート Mサイズ', N'{"brand": "ZAKKA", "category": "スカート", "style": "プリーツ", "size": "M", "material": "ポリエステル", "length": "ミディ"}'),
(@base_product + 14, N'ステンレス包丁セット', N'KNIFE-SET-ST-3', N'KITCHEN-KNIFE-SET-3PC', 13, 3, 15800.00, N'プロ仕様ステンレス包丁3本セット', N'{"brand": "HOMELIFE", "category": "調理器具", "material": "ステンレス", "pieces": 3, "includes": ["三徳包丁", "ペティナイフ", "パン切り包丁"]}'),
(@base_product + 15, N'電気ケトル 1.2L', N'KETTLE-EL-12', N'KITCHEN-KETTLE-1.2L', 13, 3, 8900.00, N'電気ケトル 1.2L 温度調節機能付き', N'{"brand": "HOMELIFE", "category": "電気製品", "capacity": "1.2L", "features": ["温度調節", "保温機能", "空焚き防止"], "power": "1200W"}'),
(@base_product + 16, N'食器セット 4人用', N'DISH-SET-4P', N'KITCHEN-DISH-SET-4', 13, 3, 12800.00, N'磁器食器セット 4人用 20ピース', N'{"brand": "HOMELIFE", "category": "食器", "material": "磁器", "persons": 4, "pieces": 20, "dishwasher_safe": 1}'),
(@base_product + 17, N'ランニングシューズ', N'RUN-SHOES-BK-26', N'SPORTS-RUN-SHOES-26', 4, 4, 12800.00, N'ランニングシューズ ブラック 26.0cm', N'{"brand": "SPORTSGEAR", "category": "シューズ", "color": "ブラック", "size": "26.0cm", "type": "ランニング", "cushion": "高反発"}'),
(@base_product + 18, N'テント 4人用', N'TENT-4P-GR', N'OUTDOOR-TENT-4PERSON', 4, 4, 28900.00, N'ドーム型テント 4人用 グリーン', N'{"brand": "SPORTSGEAR", "category": "テント", "capacity": "4人", "type": "ドーム型", "color": "グリーン", "waterproof": "3000mm", "weight": "4.2kg"}'),
(@base_product + 19, N'バックパック 30L', N'BACKPACK-30L-BL', N'OUTDOOR-BACKPACK-30L', 4, 4, 15800.00, N'トレッキングバックパック 30L ブルー', N'{"brand": "SPORTSGEAR", "category": "バックパック", "capacity": "30L", "color": "ブルー", "features": ["レインカバー", "ハイドレーション対応"], "weight": "1.8kg"}'),
(@base_product + 20, N'ヨガマット', N'YOGA-MAT-PK', N'SPORTS-YOGA-MAT', 4, 4, 3980.00, N'ヨガマット ピンク 6mm', N'{"brand": "SPORTSGEAR", "thickness": "6mm", "color": "ピンク", "material": "TPE", "size": "183cm×61cm"}'),
(@base_product + 21, N'ダンベルセット', N'DUMBBELL-SET-20', N'SPORTS-DUMBBELL-20KG', 4, 4, 12800.00, N'可変式ダンベルセット 20kg', N'{"brand": "SPORTSGEAR", "weight": "20kg", "type": "可変式", "material": "鉄製", "adjustable": 1}'),
(@base_product + 22, N'自転車 クロスバイク', N'BIKE-CROSS-BK', N'SPORTS-BIKE-CROSS', 4, 4, 58000.00, N'クロスバイク ブラック', N'{"brand": "SPORTSGEAR", "type": "クロスバイク", "color": "ブラック", "gear": "21段変速", "wheel_size": "700C"}'),
(@base_product + 23, N'プログラミング入門書', N'BOOK-PROG-001', N'BOOK-PROGRAMMING-INTRO', 5, 5, 2980.00, N'Python プログラミング入門', N'{"category": "技術書", "language": "Python", "level": "初級", "pages": 320, "publisher": "テック出版", "isbn": "978-4-12345-678-9"}'),
(@base_product + 24, N'料理レシピ本', N'BOOK-COOK-001', N'BOOK-COOKING-RECIPE', 5, 5, 980.00, N'家庭料理レシピ集 100選', N'{"category": "料理", "recipes": 100, "level": "初級〜中級", "pages": 240, "publisher": "クッキング出版", "isbn": "978-4-23456-789-0"}'),
(@base_product + 25, N'ビジネス書', N'BOOK-BIZ-001', N'BOOK-BUSINESS-SUCCESS', 5, 5, 1680.00, N'成功するビジネス戦略', N'{"category": "ビジネス", "topic": "戦略", "pages": 280, "publisher": "ビジネス出版", "isbn": "978-4-34567-890-1"}'),
(@base_product + 26, N'小説 ベストセラー', N'BOOK-NOVEL-001', N'BOOK-NOVEL-BESTSELLER', 5, 5, 880.00, N'話題の小説 ベストセラー', N'{"category": "小説", "genre": "現代文学", "pages": 350, "publisher": "文芸出版", "isbn": "978-4-45678-901-2"}'),
(@base_product + 27, N'健康・ダイエット本', N'BOOK-HEALTH-001', N'BOOK-HEALTH-DIET', 5, 5, 780.00, N'健康的なダイエット法', N'{"category": "健康", "topic": "ダイエット", "pages": 200, "publisher": "健康出版", "isbn": "978-4-56789-012-3"}'),
(@base_product + 28, N'旅行ガイドブック', N'BOOK-TRAVEL-001', N'BOOK-TRAVEL-GUIDE', 5, 5, 1880.00, N'日本全国旅行ガイド', N'{"category": "旅行", "region": "日本全国", "pages": 400, "publisher": "旅行出版", "isbn": "978-4-67890-123-4"}'),
(@base_product + 29, N'4K液晶テレビ 55インチ', N'TV-4K-55', N'ELEC-TV-4K-55INCH', 8, 6, 89800.00, N'4K対応液晶テレビ 55インチ', N'{"brand": "GLOBAL", "size": "55インチ", "resolution": "4K", "smart_tv": 1, "warranty_years": 3}'),
(@base_product + 30, N'冷蔵庫 400L', N'FRIDGE-400L', N'ELEC-FRIDGE-400L', 8, 6, 128000.00, N'省エネ冷蔵庫 400L', N'{"brand": "GLOBAL", "capacity": "400L", "energy_rating": "★★★★★", "features": ["自動製氷", "野菜室"], "warranty_years": 5}'),
(@base_product + 31, N'洗濯機 8kg', N'WASH-8KG', N'ELEC-WASHER-8KG', 8, 6, 78000.00, N'ドラム式洗濯機 8kg', N'{"brand": "GLOBAL", "capacity": "8kg", "type": "ドラム式", "features": ["乾燥機能", "節水"], "warranty_years": 3}'),
(@base_product + 32, N'エアコン 6畳用', N'AC-6J', N'ELEC-AC-6TATAMI', 8, 6, 58000.00, N'ルームエアコン 6畳用', N'{"brand": "GLOBAL", "capacity": "6畳", "energy_rating": "★★★★", "features": ["除湿", "空気清浄"], "warranty_years": 3}'),
(@base_product + 33, N'レザーハンドバッグ', N'BAG-LEATHER-BK', N'FASHION-BAG-LEATHER', 12, 7, 24800.00, N'本革ハンドバッグ ブラック', N'{"brand": "ASIA", "material": "本革", "color": "ブラック", "size": "中", "features": ["内ポケット", "ショルダーストラップ"]}'),
(@base_product + 34, N'ビジネスシューズ', N'SHOES-BIZ-BK-26', N'FASHION-SHOES-BIZ-26', 12, 2, 18900.00, N'ビジネスシューズ ブラック 26cm', N'{"brand": "ZAKKA", "type": "ビジネス", "color": "ブラック", "size": "26cm", "material": "本革"}'),
(@base_product + 35, N'腕時計 アナログ', N'WATCH-ANALOG-SV', N'FASHION-WATCH-ANALOG', 12, 2, 32000.00, N'アナログ腕時計 シルバー', N'{"brand": "ZAKKA", "type": "アナログ", "color": "シルバー", "waterproof": "10気圧", "warranty_years": 2}'),
(@base_product + 36, N'ソファ 3人掛け', N'SOFA-3P-GY', N'HOME-SOFA-3PERSON', 14, 3, 89000.00, N'3人掛けソファ グレー', N'{"brand": "HOMELIFE", "seats": 3, "color": "グレー", "material": "ファブリック", "size": "幅180cm"}'),
(@base_product + 37, N'ダイニングテーブル', N'TABLE-DINING-4P', N'HOME-TABLE-DINING', 14, 3, 45000.00, N'ダイニングテーブル 4人用', N'{"brand": "HOMELIFE", "seats": 4, "material": "木製", "size": "幅120cm×奥行80cm", "color": "ナチュラル"}'),
(@base_product + 38, N'ベッド シングル', N'BED-SINGLE-WH', N'HOME-BED-SINGLE', 14, 3, 38000.00, N'シングルベッド ホワイト', N'{"brand": "HOMELIFE", "size": "シングル", "color": "ホワイト", "material": "木製", "mattress_included": 0}'),
(@base_product + 39, N'カーテン 遮光', N'CURTAIN-BLOCK-BL', N'HOME-CURTAIN-BLOCK', 14, 3, 8900.00, N'遮光カーテン ブルー', N'{"brand": "HOMELIFE", "type": "遮光", "color": "ブルー", "size": "幅100cm×丈200cm", "light_blocking": "1級"}'),
(@base_product + 40, N'ワイヤレスマウス', N'MOUSE-WIRELESS-BK', N'PC-MOUSE-WIRELESS', 19, 1, 2980.00, N'ワイヤレスマウス ブラック', N'{"brand": "TECH", "type": "ワイヤレス", "color": "ブラック", "dpi": "1600", "battery": "単3電池×2"}'),
(@base_product + 41, N'メカニカルキーボード', N'KB-MECHANICAL-WH', N'PC-KEYBOARD-MECH', 19, 1, 12800.00, N'メカニカルキーボード ホワイト', N'{"brand": "TECH", "type": "メカニカル", "color": "ホワイト", "switch": "青軸", "backlight": 1}'),
(@base_product + 42, N'Webカメラ 1080p', N'WEBCAM-1080P', N'PC-WEBCAM-1080P', 19, 1, 5980.00, N'Webカメラ 1080p対応', N'{"brand": "TECH", "resolution": "1080p", "fps": "30fps", "microphone": "内蔵", "auto_focus": 1}'),
(@base_product + 43, N'ダウンジャケット', N'JACKET-DOWN-NV', N'FASHION-JACKET-DOWN', 10, 2, 19800.00, N'ダウンジャケット ネイビー', N'{"brand": "ZAKKA", "type": "ダウン", "color": "ネイビー", "size": "L", "season": "冬", "warmth_rating": "★★★★★"}'),
(@base_product + 44, N'サマードレス', N'DRESS-SUMMER-WH', N'FASHION-DRESS-SUMMER', 11, 7, 8900.00, N'サマードレス ホワイト', N'{"brand": "ASIA", "type": "サマードレス", "color": "ホワイト", "size": "M", "season": "夏", "material": "リネン"}'),
(@base_product + 45, N'水着 ビキニ', N'SWIMWEAR-BIKINI-BL', N'FASHION-SWIM-BIKINI', 11, 7, 6800.00, N'ビキニ水着 ブルー', N'{"brand": "ASIA", "type": "ビキニ", "color": "ブルー", "size": "M", "season": "夏", "uv_protection": 1}'),
(@base_product + 46, N'掃除機 コードレス', N'VACUUM-CORDLESS', N'HOME-VACUUM-CORDLESS', 15, 3, 28000.00, N'コードレス掃除機', N'{"brand": "HOMELIFE", "type": "コードレス", "battery_life": "60分", "weight": "2.1kg", "attachments": 5}'),
(@base_product + 47, N'空気清浄機', N'PURIFIER-AIR', N'HOME-PURIFIER-AIR', 15, 3, 18900.00, N'空気清浄機 HEPA フィルター', N'{"brand": "HOMELIFE", "filter": "HEPA", "coverage": "25畳", "features": ["PM2.5対応", "花粉対応"], "warranty_years": 2}'),
(@base_product + 48, N'加湿器 超音波式', N'HUMIDIFIER-ULTRA', N'HOME-HUMIDIFIER-ULTRA', 15, 3, 7800.00, N'超音波式加湿器', N'{"brand": "HOMELIFE", "type": "超音波式", "capacity": "4L", "coverage": "12畳", "timer": 1}');
GO
SET IDENTITY_INSERT zakka_mall.[product] OFF;
GO

ALTER TABLE zakka_mall.[product] DISABLE TRIGGER trigger_product_updated_at;
GO

UPDATE zakka_mall.[product]
   SET created_at = CAST(N'2023-01-01 00:00:00+00:00' AS DATETIMEOFFSET),
       updated_at = CAST(N'2023-01-01 00:00:00+00:00' AS DATETIMEOFFSET);
GO

ALTER TABLE zakka_mall.[product] ENABLE TRIGGER trigger_product_updated_at;
GO

-- inventory: 48 行
SET IDENTITY_INSERT zakka_mall.[inventory] ON;
GO
DECLARE @base_inventory BIGINT = (SELECT ISNULL(MAX([inventory_id]), 0) FROM zakka_mall.[inventory]);
INSERT INTO zakka_mall.[inventory] ([inventory_id], [product_id], [quantity_on_hand], [quantity_reserved], [reorder_level], [reorder_quantity]) VALUES
(@base_inventory + 1, 1, 25, 3, 10, 20),
(@base_inventory + 2, 2, 15, 2, 5, 15),
(@base_inventory + 3, 3, 30, 5, 15, 25),
(@base_inventory + 4, 4, 40, 8, 20, 30),
(@base_inventory + 5, 5, 50, 10, 25, 40),
(@base_inventory + 6, 6, 20, 4, 10, 20),
(@base_inventory + 7, 7, 35, 7, 15, 30),
(@base_inventory + 8, 8, 12, 2, 5, 15),
(@base_inventory + 9, 9, 80, 15, 30, 50),
(@base_inventory + 10, 10, 45, 8, 20, 35),
(@base_inventory + 11, 11, 25, 5, 10, 20),
(@base_inventory + 12, 12, 60, 12, 25, 40),
(@base_inventory + 13, 13, 35, 7, 15, 25),
(@base_inventory + 14, 14, 18, 3, 8, 15),
(@base_inventory + 15, 15, 55, 11, 25, 40),
(@base_inventory + 16, 16, 22, 4, 10, 20),
(@base_inventory + 17, 17, 40, 8, 20, 30),
(@base_inventory + 18, 18, 8, 1, 3, 10),
(@base_inventory + 19, 19, 28, 5, 12, 25),
(@base_inventory + 20, 20, 100, 20, 50, 80),
(@base_inventory + 21, 21, 75, 15, 30, 60),
(@base_inventory + 22, 22, 90, 18, 40, 70),
(@base_inventory + 23, 23, 12, 2, 5, 10),
(@base_inventory + 24, 24, 8, 1, 3, 8),
(@base_inventory + 25, 25, 15, 3, 6, 12),
(@base_inventory + 26, 26, 25, 5, 10, 20),
(@base_inventory + 27, 27, 18, 3, 8, 15),
(@base_inventory + 28, 28, 30, 6, 12, 25),
(@base_inventory + 29, 29, 22, 4, 10, 20),
(@base_inventory + 30, 30, 6, 1, 2, 8),
(@base_inventory + 31, 31, 10, 2, 4, 10),
(@base_inventory + 32, 32, 15, 3, 6, 12),
(@base_inventory + 33, 33, 45, 9, 20, 35),
(@base_inventory + 34, 34, 60, 12, 25, 50),
(@base_inventory + 35, 35, 20, 4, 8, 18),
(@base_inventory + 36, 36, 8, 1, 3, 10),
(@base_inventory + 37, 37, 120, 24, 50, 100),
(@base_inventory + 38, 38, 80, 16, 35, 70),
(@base_inventory + 39, 39, 65, 13, 25, 50),
(@base_inventory + 40, 40, 85, 17, 35, 70),
(@base_inventory + 41, 41, 25, 5, 10, 20),
(@base_inventory + 42, 42, 40, 8, 18, 35),
(@base_inventory + 43, 43, 20, 4, 8, 18),
(@base_inventory + 44, 44, 35, 7, 15, 30),
(@base_inventory + 45, 45, 28, 6, 12, 25),
(@base_inventory + 46, 46, 18, 3, 8, 15),
(@base_inventory + 47, 47, 22, 4, 10, 20),
(@base_inventory + 48, 48, 35, 7, 15, 30);
GO
SET IDENTITY_INSERT zakka_mall.[inventory] OFF;
GO

