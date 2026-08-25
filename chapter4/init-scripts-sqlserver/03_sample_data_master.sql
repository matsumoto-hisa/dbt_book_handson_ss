-- このファイルは tools/pg_to_tsql_data.py が
-- PostgreSQL 版 init-scripts の同名ファイルから自動生成したものです。
-- 手で編集せず、元ファイルを直してから再生成してください。

/*
EC サイト「ZakkaMall」サンプルデータ - マスタデータ
*/

USE dbt_demo;
GO

-- category: 19 行
SET IDENTITY_INSERT zakka_mall.[category] ON;
GO
DECLARE @base_category BIGINT = (SELECT ISNULL(MAX([category_id]), 0) FROM zakka_mall.[category]);
INSERT INTO zakka_mall.[category] ([category_id], [category_name], [category_code], [parent_category_id], [description]) VALUES
(@base_category + 1, N'エレクトロニクス', N'electronics', NULL, N'電子機器・家電製品'),
(@base_category + 2, N'ファッション', N'fashion', NULL, N'衣類・アクセサリー'),
(@base_category + 3, N'ホーム・キッチン', N'home_kitchen', NULL, N'家庭用品・キッチン用品'),
(@base_category + 4, N'スポーツ・アウトドア', N'sports_outdoor', NULL, N'スポーツ用品・アウトドア用品'),
(@base_category + 5, N'本・メディア', N'books_media', NULL, N'書籍・音楽・映画'),
(@base_category + 6, N'コンピュータ・IT', N'computers', 1, N'パソコン・IT機器'),
(@base_category + 7, N'スマートフォン・携帯電話', N'smartphones', 1, N'モバイル機器'),
(@base_category + 8, N'家電', N'appliances', 1, N'生活家電'),
(@base_category + 9, N'カメラ・AV機器', N'camera_av', 1, N'カメラ・オーディオビジュアル機器'),
(@base_category + 10, N'メンズファッション', N'mens_fashion', 2, N'男性向け衣類'),
(@base_category + 11, N'レディースファッション', N'womens_fashion', 2, N'女性向け衣類'),
(@base_category + 12, N'バッグ・靴・小物', N'bags_shoes', 2, N'バッグ・靴・アクセサリー'),
(@base_category + 13, N'キッチン用品', N'kitchen', 3, N'調理器具・食器'),
(@base_category + 14, N'インテリア・寝具', N'interior', 3, N'インテリア・寝具・収納'),
(@base_category + 15, N'日用品・生活雑貨', N'daily_goods', 3, N'日用品・掃除用品'),
(@base_category + 16, N'ノートパソコン', N'laptops', 6, N'ノートブック型パソコン'),
(@base_category + 17, N'デスクトップパソコン', N'desktops', 6, N'デスクトップ型パソコン'),
(@base_category + 18, N'タブレット', N'tablets', 6, N'タブレット端末'),
(@base_category + 19, N'PC周辺機器', N'pc_accessories', 6, N'マウス・キーボード・モニター等');
GO
SET IDENTITY_INSERT zakka_mall.[category] OFF;
GO

-- supplier: 7 行
SET IDENTITY_INSERT zakka_mall.[supplier] ON;
GO
DECLARE @base_supplier BIGINT = (SELECT ISNULL(MAX([supplier_id]), 0) FROM zakka_mall.[supplier]);
INSERT INTO zakka_mall.[supplier] ([supplier_id], [supplier_name], [supplier_code], [contact_email], [contact_phone], [address], [status], [contact_details]) VALUES
(@base_supplier + 1, N'テックサプライ株式会社', N'TECH001', N'contact@techsupply.co.jp', N'03-1234-5678', N'東京都渋谷区渋谷1-1-1', N'active', N'{"担当者": "田中太郎", "部署": "営業部", "FAX": "03-1234-5679"}'),
(@base_supplier + 2, N'ファッションワールド', N'FASH001', N'info@fashionworld.co.jp', N'06-2345-6789', N'大阪府大阪市中央区心斎橋1-2-3', N'active', N'{"担当者": "佐藤花子", "部署": "卸売部", "営業時間": "9:00-18:00"}'),
(@base_supplier + 3, N'ホームライフ商事', N'HOME001', N'sales@homelife.co.jp', N'052-3456-7890', N'愛知県名古屋市中区栄2-3-4', N'active', N'{"担当者": "鈴木一郎", "部署": "商品部", "配送対応": "全国"}'),
(@base_supplier + 4, N'スポーツギア株式会社', N'SPORT001', N'order@sportsgear.co.jp', N'092-4567-8901', N'福岡県福岡市博多区博多駅前3-4-5', N'active', N'{"担当者": "高橋次郎", "部署": "営業部", "専門分野": "アウトドア用品"}'),
(@base_supplier + 5, N'ブックディストリビューター', N'BOOK001', N'books@bookdist.co.jp', N'011-5678-9012', N'北海道札幌市中央区大通西4-5-6', N'active', N'{"担当者": "山田三郎", "部署": "出版営業部", "取扱ジャンル": "全般"}'),
(@base_supplier + 6, N'グローバルエレクトロニクス', N'ELEC001', N'global@electronics.co.jp', N'03-6789-0123', N'東京都港区六本木6-7-8', N'active', N'{"担当者": "Johnson Smith", "部署": "International Sales", "言語対応": "英語・日本語"}'),
(@base_supplier + 7, N'アジアファッション貿易', N'ASIA001', N'trade@asiafashion.co.jp', N'045-7890-1234', N'神奈川県横浜市西区みなとみらい7-8-9', N'active', N'{"担当者": "李美香", "部署": "貿易部", "得意分野": "アジアンファッション"}');
GO
SET IDENTITY_INSERT zakka_mall.[supplier] OFF;
GO

-- customer: 50 行
SET IDENTITY_INSERT zakka_mall.[customer] ON;
GO
DECLARE @base_customer BIGINT = (SELECT ISNULL(MAX([customer_id]), 0) FROM zakka_mall.[customer]);
INSERT INTO zakka_mall.[customer] ([customer_id], [customer_name], [email], [phone], [registration_date], [status]) VALUES
(@base_customer + 1, N'田中太郎', N'tanaka.taro@example.com', N'090-1234-5678', N'2023-01-15', N'active'),
(@base_customer + 2, N'佐藤花子', N'sato.hanako@example.com', N'080-2345-6789', N'2023-02-20', N'active'),
(@base_customer + 3, N'鈴木一郎', N'suzuki.ichiro@example.com', N'070-3456-7890', N'2023-03-10', N'active'),
(@base_customer + 4, N'高橋次郎', N'takahashi.jiro@example.com', N'090-4567-8901', N'2023-04-05', N'active'),
(@base_customer + 5, N'山田三郎', N'yamada.saburo@example.com', N'080-5678-9012', N'2023-05-12', N'active'),
(@base_customer + 6, N'伊藤美咲', N'ito.misaki@example.com', N'070-6789-0123', N'2023-06-18', N'active'),
(@base_customer + 7, N'渡辺健太', N'watanabe.kenta@example.com', N'090-7890-1234', N'2023-07-22', N'active'),
(@base_customer + 8, N'中村由美', N'nakamura.yumi@example.com', N'080-8901-2345', N'2023-08-30', N'active'),
(@base_customer + 9, N'小林大輔', N'kobayashi.daisuke@example.com', N'070-9012-3456', N'2023-09-14', N'active'),
(@base_customer + 10, N'加藤麻衣', N'kato.mai@example.com', N'090-0123-4567', N'2023-10-08', N'active'),
(@base_customer + 11, N'吉田雄介', N'yoshida.yusuke@example.com', N'080-1234-5678', N'2023-11-25', N'active'),
(@base_customer + 12, N'松本さくら', N'matsumoto.sakura@example.com', N'070-2345-6789', N'2023-12-03', N'active'),
(@base_customer + 13, N'井上拓也', N'inoue.takuya@example.com', N'090-3456-7890', N'2024-01-10', N'active'),
(@base_customer + 14, N'木村愛子', N'kimura.aiko@example.com', N'080-4567-8901', N'2024-01-10', N'active'),
(@base_customer + 15, N'斎藤博', N'saito.hiroshi@example.com', N'070-5678-9012', N'2024-01-10', N'active'),
(@base_customer + 16, N'森田直子', N'morita.naoko@example.com', N'090-6789-0123', N'2023-04-12', N'active'),
(@base_customer + 17, N'清水雄一', N'shimizu.yuichi@example.com', N'080-7890-1234', N'2023-05-28', N'active'),
(@base_customer + 18, N'橋本麻衣', N'hashimoto.mai@example.com', N'070-8901-2345', N'2023-06-15', N'active'),
(@base_customer + 19, N'石川浩二', N'ishikawa.koji@example.com', N'090-9012-3456', N'2023-07-22', N'active'),
(@base_customer + 20, N'斎藤優子', N'saito.yuko@example.com', N'080-0123-4567', N'2023-08-18', N'active'),
(@base_customer + 21, N'前田信也', N'maeda.shinya@example.com', N'070-1234-5678', N'2023-09-05', N'active'),
(@base_customer + 22, N'藤田千春', N'fujita.chiharu@example.com', N'090-2345-6789', N'2023-10-11', N'active'),
(@base_customer + 23, N'岡田拓也', N'okada.takuya@example.com', N'080-3456-7890', N'2023-11-27', N'active'),
(@base_customer + 24, N'村上綾香', N'murakami.ayaka@example.com', N'070-4567-8901', N'2023-12-13', N'active'),
(@base_customer + 25, N'長谷川健', N'hasegawa.ken@example.com', N'090-5678-9012', N'2024-01-09', N'active'),
(@base_customer + 26, N'近藤美穂', N'kondo.miho@example.com', N'080-6789-0123', N'2024-02-25', N'active'),
(@base_customer + 27, N'後藤正樹', N'goto.masaki@example.com', N'070-7890-1234', N'2024-03-01', N'active'),
(@base_customer + 28, N'坂本理恵', N'sakamoto.rie@example.com', N'090-8901-2345', N'2023-03-20', N'active'),
(@base_customer + 29, N'内田慎一', N'uchida.shinichi@example.com', N'080-9012-3456', N'2023-04-07', N'active'),
(@base_customer + 30, N'西村香織', N'nishimura.kaori@example.com', N'070-0123-4567', N'2023-05-14', N'active'),
(@base_customer + 31, N'平野大介', N'hirano.daisuke@example.com', N'090-1234-5679', N'2023-06-30', N'active'),
(@base_customer + 32, N'三浦恵美', N'miura.emi@example.com', N'080-2345-6780', N'2023-07-17', N'active'),
(@base_customer + 33, N'原田光男', N'harada.mitsuo@example.com', N'070-3456-7891', N'2023-08-03', N'active'),
(@base_customer + 34, N'菊地裕子', N'kikuchi.yuko@example.com', N'090-4567-8902', N'2023-09-19', N'active'),
(@base_customer + 35, N'野村秀樹', N'nomura.hideki@example.com', N'080-5678-9013', N'2023-10-06', N'active'),
(@base_customer + 36, N'大野智子', N'ohno.tomoko@example.com', N'070-6789-0124', N'2023-11-22', N'active'),
(@base_customer + 37, N'福田和彦', N'fukuda.kazuhiko@example.com', N'090-7890-1235', N'2023-12-09', N'active'),
(@base_customer + 38, N'上田真由美', N'ueda.mayumi@example.com', N'080-8901-2346', N'2024-01-26', N'active'),
(@base_customer + 39, N'杉山俊介', N'sugiyama.shunsuke@example.com', N'070-9012-3457', N'2024-02-12', N'active'),
(@base_customer + 40, N'青木恵', N'aoki.megumi@example.com', N'090-0123-4568', N'2024-03-01', N'active'),
(@base_customer + 41, N'竹内健一', N'takeuchi.kenichi@example.com', N'080-1234-5679', N'2023-01-28', N'active'),
(@base_customer + 42, N'小川美紀', N'ogawa.miki@example.com', N'070-2345-6780', N'2023-02-15', N'active'),
(@base_customer + 43, N'池田雅人', N'ikeda.masato@example.com', N'090-3456-7891', N'2023-03-04', N'active'),
(@base_customer + 44, N'山口千恵', N'yamaguchi.chie@example.com', N'080-4567-8902', N'2023-04-21', N'active'),
(@base_customer + 45, N'金子隆志', N'kaneko.takashi@example.com', N'070-5678-9013', N'2023-05-08', N'active'),
(@base_customer + 46, N'宮崎美和', N'miyazaki.miwa@example.com', N'090-6789-0124', N'2023-06-25', N'active'),
(@base_customer + 47, N'島田浩', N'shimada.hiroshi@example.com', N'080-7890-1235', N'2023-07-12', N'active'),
(@base_customer + 48, N'今井由香', N'imai.yuka@example.com', N'070-8901-2346', N'2023-08-29', N'active'),
(@base_customer + 49, N'横山誠', N'yokoyama.makoto@example.com', N'090-9012-3457', N'2023-09-16', N'active'),
(@base_customer + 50, N'田村恵子', N'tamura.keiko@example.com', N'080-0123-4568', N'2023-10-03', N'active');
GO
SET IDENTITY_INSERT zakka_mall.[customer] OFF;
GO

ALTER TABLE zakka_mall.[customer] DISABLE TRIGGER trigger_customer_updated_at;
GO

UPDATE zakka_mall.[customer]
   SET created_at = CAST(registration_date AS DATETIMEOFFSET),
       updated_at = CAST(registration_date AS DATETIMEOFFSET);
GO

ALTER TABLE zakka_mall.[customer] ENABLE TRIGGER trigger_customer_updated_at;
GO

-- customer_address: 51 行
SET IDENTITY_INSERT zakka_mall.[customer_address] ON;
GO
DECLARE @base_customer_address BIGINT = (SELECT ISNULL(MAX([address_id]), 0) FROM zakka_mall.[customer_address]);
INSERT INTO zakka_mall.[customer_address] ([address_id], [customer_id], [address_type], [postal_code], [prefecture], [city], [address_line1], [address_line2], [is_default]) VALUES
(@base_customer_address + 1, 1, N'both', N'150-0001', N'東京都', N'渋谷区', N'神宮前1-2-3', N'マンション神宮前101', 1),
(@base_customer_address + 2, 2, N'shipping', N'530-0001', N'大阪府', N'大阪市北区', N'梅田2-3-4', N'タワーマンション梅田502', 1),
(@base_customer_address + 3, 2, N'billing', N'530-0002', N'大阪府', N'大阪市北区', N'曽根崎1-1-1', N'佐藤ビル3F', 0),
(@base_customer_address + 4, 3, N'both', N'460-0008', N'愛知県', N'名古屋市中区', N'栄3-4-5', N'プラザ栄201', 1),
(@base_customer_address + 5, 4, N'both', N'812-0011', N'福岡県', N'福岡市博多区', N'博多駅前4-5-6', N'ステーション博多301', 1),
(@base_customer_address + 6, 5, N'both', N'060-0001', N'北海道', N'札幌市中央区', N'北1条西5-6-7', N'センタービル札幌401', 1),
(@base_customer_address + 7, 6, N'both', N'220-0012', N'神奈川県', N'横浜市西区', N'みなとみらい6-7-8', N'オーシャンタワー1205', 1),
(@base_customer_address + 8, 7, N'both', N'980-0021', N'宮城県', N'仙台市青葉区', N'中央7-8-9', N'グリーンハイツ仙台303', 1),
(@base_customer_address + 9, 8, N'both', N'730-0011', N'広島県', N'広島市中区', N'基町8-9-10', N'パークサイド広島501', 1),
(@base_customer_address + 10, 9, N'both', N'760-0017', N'香川県', N'高松市', N'番町9-10-11', N'サンシャイン高松201', 1),
(@base_customer_address + 11, 10, N'both', N'900-0015', N'沖縄県', N'那覇市', N'久茂地10-11-12', N'トロピカル那覇401', 1),
(@base_customer_address + 12, 11, N'both', N'951-8067', N'新潟県', N'新潟市中央区', N'本町11-12-13', N'スノーパレス新潟301', 1),
(@base_customer_address + 13, 12, N'both', N'390-0811', N'長野県', N'松本市', N'中央12-13-14', N'アルプスビュー松本201', 1),
(@base_customer_address + 14, 13, N'both', N'420-0853', N'静岡県', N'静岡市葵区', N'追手町13-14-15', N'キャッスル静岡501', 1),
(@base_customer_address + 15, 14, N'both', N'640-8137', N'和歌山県', N'和歌山市', N'吹上14-15-16', N'オレンジハウス和歌山301', 1),
(@base_customer_address + 16, 15, N'both', N'770-0832', N'徳島県', N'徳島市', N'寺島本町西15-16-17', N'リバーサイド徳島201', 1),
(@base_customer_address + 17, 16, N'both', N'100-0001', N'東京都', N'千代田区', N'千代田1-1-1', N'千代田マンション101', 1),
(@base_customer_address + 18, 17, N'both', N'550-0001', N'大阪府', N'大阪市西区', N'土佐堀1-2-3', N'土佐堀ハイツ202', 1),
(@base_customer_address + 19, 18, N'both', N'231-0001', N'神奈川県', N'横浜市中区', N'太田町2-3-4', N'太田町レジデンス303', 1),
(@base_customer_address + 20, 19, N'both', N'450-0001', N'愛知県', N'名古屋市中村区', N'那古野3-4-5', N'那古野タワー404', 1),
(@base_customer_address + 21, 20, N'both', N'810-0001', N'福岡県', N'福岡市中央区', N'天神4-5-6', N'天神プラザ505', 1),
(@base_customer_address + 22, 21, N'both', N'980-0001', N'宮城県', N'仙台市青葉区', N'一番町5-6-7', N'一番町ビル606', 1),
(@base_customer_address + 23, 22, N'both', N'730-0001', N'広島県', N'広島市中区', N'大手町6-7-8', N'大手町センター707', 1),
(@base_customer_address + 24, 23, N'both', N'700-0001', N'岡山県', N'岡山市北区', N'表町7-8-9', N'表町マンション808', 1),
(@base_customer_address + 25, 24, N'both', N'760-0001', N'香川県', N'高松市', N'寿町8-9-10', N'寿町ハイツ909', 1),
(@base_customer_address + 26, 25, N'both', N'790-0001', N'愛媛県', N'松山市', N'湊町9-10-11', N'湊町レジデンス1010', 1),
(@base_customer_address + 27, 26, N'both', N'870-0001', N'大分県', N'大分市', N'府内町10-11-12', N'府内町タワー1111', 1),
(@base_customer_address + 28, 27, N'both', N'860-0001', N'熊本県', N'熊本市中央区', N'手取本町11-12-13', N'手取本町プラザ1212', 1),
(@base_customer_address + 29, 28, N'both', N'890-0001', N'鹿児島県', N'鹿児島市', N'山下町12-13-14', N'山下町ビル1313', 1),
(@base_customer_address + 30, 29, N'both', N'900-0001', N'沖縄県', N'那覇市', N'港町13-14-15', N'港町マンション1414', 1),
(@base_customer_address + 31, 30, N'both', N'950-0001', N'新潟県', N'新潟市東区', N'物見山14-15-16', N'物見山ハイツ1515', 1),
(@base_customer_address + 32, 31, N'both', N'380-0001', N'長野県', N'長野市', N'大字鶴賀15-16-17', N'鶴賀レジデンス1616', 1),
(@base_customer_address + 33, 32, N'both', N'400-0001', N'山梨県', N'甲府市', N'愛宕町16-17-18', N'愛宕町タワー1717', 1),
(@base_customer_address + 34, 33, N'both', N'410-0001', N'静岡県', N'沼津市', N'大手町17-18-19', N'大手町プラザ1818', 1),
(@base_customer_address + 35, 34, N'both', N'500-0001', N'岐阜県', N'岐阜市', N'橋本町18-19-20', N'橋本町ビル1919', 1),
(@base_customer_address + 36, 35, N'both', N'520-0001', N'滋賀県', N'大津市', N'京町19-20-21', N'京町マンション2020', 1),
(@base_customer_address + 37, 36, N'both', N'600-0001', N'京都府', N'京都市下京区', N'四条通20-21-22', N'四条通ハイツ2121', 1),
(@base_customer_address + 38, 37, N'both', N'630-0001', N'奈良県', N'奈良市', N'法華寺町21-22-23', N'法華寺町レジデンス2222', 1),
(@base_customer_address + 39, 38, N'both', N'650-0001', N'兵庫県', N'神戸市中央区', N'加納町22-23-24', N'加納町タワー2323', 1),
(@base_customer_address + 40, 39, N'both', N'680-0001', N'鳥取県', N'鳥取市', N'浜坂23-24-25', N'浜坂プラザ2424', 1),
(@base_customer_address + 41, 40, N'both', N'690-0001', N'島根県', N'松江市', N'朝日町24-25-26', N'朝日町ビル2525', 1),
(@base_customer_address + 42, 41, N'both', N'710-0001', N'岡山県', N'倉敷市', N'本町25-26-27', N'本町マンション2626', 1),
(@base_customer_address + 43, 42, N'both', N'750-0001', N'山口県', N'下関市', N'赤間町26-27-28', N'赤間町ハイツ2727', 1),
(@base_customer_address + 44, 43, N'both', N'770-0001', N'徳島県', N'徳島市', N'新町橋27-28-29', N'新町橋レジデンス2828', 1),
(@base_customer_address + 45, 44, N'both', N'780-0001', N'高知県', N'高知市', N'本町28-29-30', N'本町タワー2929', 1),
(@base_customer_address + 46, 45, N'both', N'800-0001', N'福岡県', N'北九州市門司区', N'西海岸29-30-31', N'西海岸プラザ3030', 1),
(@base_customer_address + 47, 46, N'both', N'840-0001', N'佐賀県', N'佐賀市', N'駅前中央30-31-32', N'駅前中央ビル3131', 1),
(@base_customer_address + 48, 47, N'both', N'850-0001', N'長崎県', N'長崎市', N'江戸町31-32-33', N'江戸町マンション3232', 1),
(@base_customer_address + 49, 48, N'both', N'880-0001', N'宮崎県', N'宮崎市', N'橘通東32-33-34', N'橘通東ハイツ3333', 1),
(@base_customer_address + 50, 49, N'both', N'010-0001', N'秋田県', N'秋田市', N'中通33-34-35', N'中通レジデンス3434', 1),
(@base_customer_address + 51, 50, N'both', N'020-0001', N'岩手県', N'盛岡市', N'中央通34-35-36', N'中央通タワー3535', 1);
GO
SET IDENTITY_INSERT zakka_mall.[customer_address] OFF;
GO

