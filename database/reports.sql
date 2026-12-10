USE annas_flooring;
-- 1. Best customers: successful payments on completed installations.
SELECT c.client_id, CONCAT(u.fname,' ',u.lname) AS client,
       COUNT(DISTINCT o.installation_order_id) AS completed_projects,
       SUM(pay.amount) AS total_paid
FROM payments pay
JOIN bills b ON b.bill_id=pay.bill_id
JOIN installation_orders o ON o.installation_order_id=b.installation_order_id
JOIN project_requests p ON p.project_id=o.project_id
JOIN clients c ON c.client_id=p.client_id
JOIN users u ON u.user_id=c.user_id
WHERE pay.status='succeeded' AND o.status='completed'
GROUP BY c.client_id,client ORDER BY total_paid DESC;

-- 2. Window shoppers: at least three requests and no accepted quote ever.
SELECT c.client_id, CONCAT(u.fname,' ',u.lname) AS client,u.email,
       COUNT(DISTINCT p.project_id) AS request_count
FROM clients c JOIN users u ON u.user_id=c.user_id
JOIN project_requests p ON p.client_id=c.client_id
WHERE NOT EXISTS (
  SELECT 1 FROM project_requests p2 JOIN quotes q ON q.project_id=p2.project_id
  WHERE p2.client_id=c.client_id AND q.status='accepted'
)
GROUP BY c.client_id,client,u.email
HAVING COUNT(DISTINCT p.project_id)>=3 ORDER BY request_count DESC;

-- 3. Accepted quotes in a user-selected month. Set these two variables first.
SET @report_year=2026; SET @report_month=3;
SELECT q.quote_id,p.project_id,CONCAT(u.fname,' ',u.lname) AS client,
       p.service_address,q.responded_at AS accepted_at,q.total_price AS quoted_amount,
       o.scheduled_start,o.scheduled_end
FROM quotes q JOIN project_requests p ON p.project_id=q.project_id
JOIN clients c ON c.client_id=p.client_id JOIN users u ON u.user_id=c.user_id
LEFT JOIN installation_orders o ON o.quote_id=q.quote_id
WHERE q.status='accepted' AND YEAR(q.responded_at)=@report_year AND MONTH(q.responded_at)=@report_month
ORDER BY q.responded_at;

-- 4. Registered clients who have never submitted a project request.
SELECT c.client_id,CONCAT(u.fname,' ',u.lname) AS client,u.email,c.registered_at
FROM clients c JOIN users u ON u.user_id=c.user_id
WHERE NOT EXISTS(SELECT 1 FROM project_requests p WHERE p.client_id=c.client_id)
ORDER BY c.registered_at DESC;

-- 5. All completed projects tied for the largest room area.
WITH areas AS (
 SELECT o.installation_order_id,o.project_id,o.completion_date,o.agreed_total,
        SUM(COALESCE(r.area_sqft,r.width_ft*r.length_ft,0)) AS area
 FROM installation_orders o JOIN rooms r ON r.project_id=o.project_id
 WHERE o.status='completed'
 GROUP BY o.installation_order_id,o.project_id,o.completion_date,o.agreed_total
), ranked AS (SELECT areas.*,MAX(area) OVER() AS max_area FROM areas)
SELECT r.installation_order_id,r.project_id,CONCAT(u.fname,' ',u.lname) AS client,
       r.area AS total_square_feet,r.completion_date,r.agreed_total AS total_project_price
FROM ranked r JOIN project_requests p ON p.project_id=r.project_id
JOIN clients c ON c.client_id=p.client_id JOIN users u ON u.user_id=c.user_id
WHERE r.area=r.max_area;

-- 6. Popularity based on actual installed quantity; includes products with zero usage.
SELECT pc.material_id,pc.name,
       COALESCE(SUM(CASE WHEN o.status='completed' AND mu.unit='sq_ft' THEN mu.actual_quantity ELSE 0 END),0) AS total_installed_square_feet,
       'sq_ft' AS unit
FROM product_catalog pc LEFT JOIN material_usage mu ON mu.material_id=pc.material_id
LEFT JOIN installation_orders o ON o.installation_order_id=mu.installation_order_id
GROUP BY pc.material_id,pc.name ORDER BY total_installed_square_feet DESC,pc.name;

-- 7. Completed jobs where actual material use exceeded estimate by at least 10%.
SELECT CONCAT(u.fname,' ',u.lname) AS client,o.installation_order_id,pc.name AS product,
       mu.estimated_quantity,mu.actual_quantity,
       ROUND((mu.actual_quantity-mu.estimated_quantity)/NULLIF(mu.estimated_quantity,0)*100,2) AS percentage_difference,
       ROUND((mu.actual_quantity-mu.estimated_quantity)*mu.actual_unit_cost,2) AS additional_material_cost
FROM material_usage mu JOIN installation_orders o ON o.installation_order_id=mu.installation_order_id
JOIN project_requests p ON p.project_id=o.project_id JOIN clients c ON c.client_id=p.client_id
JOIN users u ON u.user_id=c.user_id JOIN product_catalog pc ON pc.material_id=mu.material_id
WHERE o.status='completed' AND mu.estimated_quantity>0
  AND mu.unit='sq_ft' AND mu.actual_quantity>=mu.estimated_quantity*1.10
ORDER BY percentage_difference DESC;

-- 8. Unpaid balances more than seven days past the due date.
SELECT CONCAT(u.fname,' ',u.lname) AS client,b.bill_id AS bill_number,b.bill_date,
       b.total_amount-COALESCE(paid.paid,0) AS amount_due,
       DATEDIFF(CURDATE(),DATE(b.bill_date)) AS days_outstanding
FROM bills b JOIN installation_orders o ON o.installation_order_id=b.installation_order_id
JOIN project_requests p ON p.project_id=o.project_id JOIN clients c ON c.client_id=p.client_id
JOIN users u ON u.user_id=c.user_id
LEFT JOIN (SELECT bill_id,SUM(amount) paid FROM payments WHERE status='succeeded' GROUP BY bill_id) paid
  ON paid.bill_id=b.bill_id
WHERE b.status IN('issued','partially_paid','disputed') AND DATEDIFF(CURDATE(),b.due_date)>7
  AND b.total_amount>COALESCE(paid.paid,0) ORDER BY days_outstanding DESC;

-- 9. At least two overdue bills and no bill paid during the first seven days after due date.
WITH bill_stats AS (
 SELECT b.bill_id,p.client_id,b.bill_date,b.due_date,b.total_amount,
        COALESCE(SUM(CASE WHEN pay.status='succeeded' THEN pay.amount END),0) AS paid,
        MAX(CASE WHEN pay.status='succeeded' THEN pay.paid_at END) AS last_paid_at
 FROM bills b JOIN installation_orders o ON o.installation_order_id=b.installation_order_id
 JOIN project_requests p ON p.project_id=o.project_id
 LEFT JOIN payments pay ON pay.bill_id=b.bill_id
 WHERE b.status<>'void'
 GROUP BY b.bill_id,p.client_id,b.bill_date,b.due_date,b.total_amount
), per_client AS (
 SELECT client_id,
   SUM(CASE WHEN (paid<total_amount AND DATEDIFF(CURDATE(),due_date)>7) OR (paid>=total_amount AND DATE(last_paid_at)>DATE_ADD(due_date,INTERVAL 7 DAY)) THEN 1 ELSE 0 END) AS overdue_count,
   SUM(CASE WHEN paid>=total_amount AND last_paid_at>due_date AND last_paid_at<=DATE_ADD(due_date,INTERVAL 7 DAY) THEN 1 ELSE 0 END) AS paid_within_7_days
 FROM bill_stats GROUP BY client_id
)
SELECT c.client_id,CONCAT(u.fname,' ',u.lname) AS client,pc.overdue_count
FROM per_client pc JOIN clients c ON c.client_id=pc.client_id JOIN users u ON u.user_id=c.user_id
WHERE pc.overdue_count>=2 AND pc.paid_within_7_days=0 ORDER BY pc.overdue_count DESC;

-- 10. Clients who paid every bill within 24 hours of bill generation.
WITH per_bill AS (
 SELECT b.bill_id,p.client_id,b.bill_date,b.total_amount,
        MAX(CASE WHEN pay.status='succeeded' THEN pay.paid_at END) AS last_paid_at,
        SUM(CASE WHEN pay.status='succeeded' THEN pay.amount ELSE 0 END) AS paid_amount
 FROM bills b JOIN installation_orders o ON o.installation_order_id=b.installation_order_id
 JOIN project_requests p ON p.project_id=o.project_id
 LEFT JOIN payments pay ON pay.bill_id=b.bill_id
 WHERE b.status<>'void'
 GROUP BY b.bill_id,p.client_id,b.bill_date,b.total_amount
), eligible AS (
 SELECT client_id,COUNT(*) AS bill_count,SUM(paid_amount) AS total_paid,
        AVG(TIMESTAMPDIFF(MINUTE,bill_date,last_paid_at)) AS avg_minutes
 FROM per_bill GROUP BY client_id
 HAVING COUNT(*)>0 AND COUNT(last_paid_at)=COUNT(*) AND MIN(paid_amount-total_amount)>=0
    AND MAX(TIMESTAMPDIFF(MINUTE,bill_date,last_paid_at))<=24*60
)
SELECT c.client_id,CONCAT(u.fname,' ',u.lname) AS client,e.bill_count,e.total_paid,
       ROUND(e.avg_minutes/60,2) AS average_payment_hours
FROM eligible e JOIN clients c ON c.client_id=e.client_id JOIN users u ON u.user_id=c.user_id
ORDER BY e.total_paid DESC;
