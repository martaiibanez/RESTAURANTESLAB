-- 1) ¿Cuál es la cantidad total que gastó cada cliente en el restaurante?
SELECT
  s.customer_id,
  SUM(m.price) AS total_gastado
FROM sales s
JOIN menu m ON s.product_id = m.product_id
GROUP BY s.customer_id;
 
-- 2) ¿Cuántos días ha visitado cada cliente el restaurante?
SELECT
  customer_id,
  COUNT(DISTINCT order_date) AS dias_visitados
FROM sales
GROUP BY customer_id;
 
-- 3) ¿Cuál fue el primer artículo del menú comprado por cada cliente?
SELECT DISTINCT
  s.customer_id,
  FIRST_VALUE(m.product_name) OVER (
    PARTITION BY s.customer_id
    ORDER BY s.order_date, s.product_id
  ) AS primer_articulo
FROM sales s
JOIN menu m ON s.product_id = m.product_id;
 
-- 4. ¿Cuál es el artículo más comprado en el menú y cuántas veces se compró?
SELECT
  m.product_name,
  COUNT(*) AS veces_comprado
FROM sales s
JOIN menu m ON s.product_id = m.product_id
GROUP BY m.product_name
ORDER BY veces_comprado DESC
LIMIT 1;
 
-- 5. ¿Qué artículo fue el más popular para cada cliente?
WITH conteo AS (
  SELECT
    s.customer_id,
    m.product_name,
    COUNT(*) AS total_compras,
    ROW_NUMBER() OVER (PARTITION BY s.customer_id ORDER BY COUNT(*) DESC) AS fila
  FROM sales s
  JOIN menu m ON s.product_id = m.product_id
  GROUP BY s.customer_id, m.product_name
)
SELECT
  customer_id,
  product_name AS articulo_mas_popular,
  total_compras
FROM conteo
WHERE fila = 1;
 
-- 6. ¿Qué artículo compró primero el cliente después de convertirse en miembro?
WITH joined AS (
  SELECT
    s.customer_id,
    s.order_date,
    m.product_name,
    me.join_date
  FROM sales s
  JOIN menu m ON s.product_id = m.product_id
  JOIN members me ON s.customer_id = me.customer_id
  WHERE s.order_date >= me.join_date
)
SELECT
  customer_id,
  FIRST_VALUE(product_name) OVER (
    PARTITION BY customer_id ORDER BY order_date
  ) AS primer_articulo_despues_miembro
FROM joined
GROUP BY customer_id, product_name, order_date
ORDER BY customer_id;
 
-- 7. ¿Qué artículo se compró justo antes de convertirse en miembro?
WITH joined AS (
  SELECT
    s.customer_id,
    s.order_date,
    m.product_name,
    me.join_date
  FROM sales s
  JOIN menu m ON s.product_id = m.product_id
  JOIN members me ON s.customer_id = me.customer_id
  WHERE s.order_date < me.join_date
)
SELECT
  customer_id,
  product_name AS articulo_antes_de_miembro
FROM (
  SELECT *,
    ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY order_date DESC) AS fila
  FROM joined
) AS ordenado
WHERE fila = 1;
 
-- 8. Total de artículos y gasto por cada miembro antes de convertirse en miembro
SELECT
  s.customer_id,
  COUNT(*) AS total_articulos,
  SUM(m.price) AS total_gastado
FROM sales s
JOIN menu m ON s.product_id = m.product_id
JOIN members me ON s.customer_id = me.customer_id
WHERE s.order_date < me.join_date
GROUP BY s.customer_id;
 
-- 9. Si cada $1 equivale a 10 puntos, y sushi tiene multiplicador 2x, ¿cuántos puntos tendría cada cliente?
WITH joined AS (
  SELECT
    s.customer_id,
    s.order_date,
    m.product_name,
    m.price,
    me.join_date
  FROM sales s
  JOIN menu m ON s.product_id = m.product_id
  JOIN members me ON s.customer_id = me.customer_id
  WHERE s.order_date >= me.join_date
)
SELECT
  customer_id,
  SUM(
    CASE
      WHEN product_name = 'sushi' THEN price * 10 * 2
      ELSE price * 10
    END
  ) AS puntos
FROM joined
GROUP BY customer_id;
 
-- 10. ¿Cuántos puntos tienen los clientes A y B a fines de enero (doble puntos en primera semana como miembro)?
WITH joined AS (
  SELECT
    s.customer_id,
    s.order_date,
    m.product_name,
    m.price,
    me.join_date,
    DATEDIFF(s.order_date, me.join_date) AS dias_despues_union
  FROM sales s
  JOIN menu m ON s.product_id = m.product_id
  JOIN members me ON s.customer_id = me.customer_id
  WHERE s.order_date >= me.join_date AND s.order_date <= '2021-01-31'
)
SELECT
  customer_id,
  SUM(
    CASE
      WHEN dias_despues_union <= 6 THEN
        CASE
          WHEN product_name = 'sushi' THEN price * 40
          ELSE price * 20
        END
      ELSE
        CASE
          WHEN product_name = 'sushi' THEN price * 20
          ELSE price * 10
        END
    END
  ) AS puntos_totales_enero
FROM joined
GROUP BY customer_id;