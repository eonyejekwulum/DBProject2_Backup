USE annas_flooring;
INSERT IGNORE INTO product_categories(name,description) VALUES
('Hardwood','Solid and engineered hardwood flooring'),('Laminate','Laminate flooring'),('Vinyl','Luxury vinyl plank and tile'),('Ceramic Tile','Ceramic flooring tile'),('Porcelain Tile','Porcelain flooring tile'),('Carpet','Carpet flooring'),('Other','Other flooring materials');
INSERT INTO product_catalog(category_id,name,material,dimensions,color,description,type,coverage_per_box,unit_price,pricing_unit,brand,sku)
SELECT c.category_id,'Solid Oak Hardwood','Solid oak','3.25 in wide','Natural oak','Traditional solid oak hardwood flooring.','Hardwood',NULL,7.50,'sq_ft','Anna Select','AOAK-001' FROM product_categories c WHERE c.name='Hardwood'
ON DUPLICATE KEY UPDATE unit_price=VALUES(unit_price);
INSERT INTO product_catalog(category_id,name,material,dimensions,color,description,type,coverage_per_box,unit_price,pricing_unit,brand,sku)
SELECT c.category_id,'Engineered Wood','Engineered wood','5 in plank','Natural oak','Stable engineered wood flooring.','Hardwood',NULL,6.25,'sq_ft','Anna Select','ENG-001' FROM product_categories c WHERE c.name='Hardwood'
ON DUPLICATE KEY UPDATE unit_price=VALUES(unit_price);
INSERT INTO product_catalog(category_id,name,material,dimensions,color,description,type,coverage_per_box,unit_price,pricing_unit,brand,sku)
SELECT c.category_id,'Luxury Vinyl Plank','Waterproof vinyl','7 x 48 in','Warm oak','Water-resistant luxury vinyl plank.','Vinyl',23.77,4.25,'sq_ft','Anna Select','LVP-001' FROM product_categories c WHERE c.name='Vinyl'
ON DUPLICATE KEY UPDATE unit_price=VALUES(unit_price);
INSERT INTO product_catalog(category_id,name,material,dimensions,color,description,type,coverage_per_box,unit_price,pricing_unit,brand,sku)
SELECT c.category_id,'Laminate Flooring','Laminate','12 x 48 in','Gray oak','Durable laminate flooring.','Laminate',20.00,3.50,'sq_ft','Anna Select','LAM-001' FROM product_categories c WHERE c.name='Laminate'
ON DUPLICATE KEY UPDATE unit_price=VALUES(unit_price);
INSERT INTO product_catalog(category_id,name,material,dimensions,color,description,type,coverage_per_box,unit_price,pricing_unit,brand,sku)
SELECT c.category_id,'Porcelain Tile 12 x 24','Porcelain','12 x 24 in','Stone gray','Porcelain tile for floors.','Porcelain Tile',15.50,3.95,'sq_ft','Anna Select','POR-1224' FROM product_categories c WHERE c.name='Porcelain Tile'
ON DUPLICATE KEY UPDATE unit_price=VALUES(unit_price);
INSERT INTO product_catalog(category_id,name,material,dimensions,color,description,type,coverage_per_box,unit_price,pricing_unit,brand,sku)
SELECT c.category_id,'Ceramic Tile 12 x 12','Ceramic','12 x 12 in','Ivory','Ceramic floor tile.','Ceramic Tile',12.00,2.75,'sq_ft','Anna Select','CER-1212' FROM product_categories c WHERE c.name='Ceramic Tile'
ON DUPLICATE KEY UPDATE unit_price=VALUES(unit_price);
INSERT INTO product_catalog(category_id,name,material,dimensions,color,description,type,coverage_per_box,unit_price,pricing_unit,brand,sku)
SELECT c.category_id,'Carpet','Polyester blend','12 ft roll','Beige','Residential carpet.','Carpet',NULL,3.25,'sq_ft','Anna Select','CAR-001' FROM product_categories c WHERE c.name='Carpet'
ON DUPLICATE KEY UPDATE unit_price=VALUES(unit_price);
