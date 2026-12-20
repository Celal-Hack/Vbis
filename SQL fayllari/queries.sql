-- Campus Online — Milestone 4: SQL sorğuları (PostgreSQL 16)
-- Əvvəlcə Milestone 3-ün schema.sql və insert.sql faylları icra edilməlidir.
SET search_path TO campus;

-- ===== 1. JOIN SORĞULARI =====

-- Q1 (INNER JOIN, 3 cədvəl): hər layihənin kateqoriyası və sahibi
SELECT p.project_id, p.project_name, c.category_name, u.full_name AS owner_name, p.status
FROM project p
INNER JOIN category c ON c.category_id = p.category_id
INNER JOIN users u    ON u.user_id = p.owner_user_id
ORDER BY p.project_id;

-- Q2 (LEFT JOIN): bütün rollar; hələ aktiv üzvü olmayan rollar da görünür
SELECT p.project_name, r.role_name, r.slots_total,
       count(m.project_member_id) AS active_members
FROM project_role r
JOIN project p ON p.project_id = r.project_id
LEFT JOIN project_member m ON m.role_id = r.role_id AND m.membership_status = 'active'
GROUP BY p.project_name, r.role_id, r.role_name, r.slots_total
ORDER BY active_members, p.project_name;

-- Q3 (5 cədvəlli JOIN): aktiv üzvlər, rolu, layihəsi və layihə sahibi
SELECT u.full_name AS member, r.role_name, p.project_name, o.full_name AS owner_name, c.category_name
FROM project_member m
JOIN users u         ON u.user_id = m.user_id
JOIN project_role r  ON r.role_id = m.role_id
JOIN project p       ON p.project_id = r.project_id
JOIN users o         ON o.user_id = p.owner_user_id
JOIN category c      ON c.category_id = p.category_id
WHERE m.membership_status = 'active'
ORDER BY p.project_name, member;

-- ===== 2. AQREQAT SORĞULARI =====

-- Q4: kateqoriya üzrə layihə sayı (ən azı 1 layihəsi olanlar)
SELECT c.category_name, count(p.project_id) AS project_count
FROM category c
LEFT JOIN project p ON p.category_id = c.category_id
GROUP BY c.category_name
HAVING count(p.project_id) >= 1
ORDER BY project_count DESC, c.category_name;

-- Q5: bacarıq üzrə istifadəçi sayı, orta/min/maks təcrübə (ən azı 2 istifadəçi)
SELECT s.skill_name, count(*) AS users_count,
       round(avg(us.years_experience), 2) AS avg_years,
       min(us.years_experience) AS min_years, max(us.years_experience) AS max_years,
       count(*) FILTER (WHERE us.can_mentor) AS mentors
FROM user_skill us
JOIN skill s ON s.skill_id = us.skill_id
GROUP BY s.skill_name
HAVING count(*) >= 2
ORDER BY users_count DESC, s.skill_name;

-- Q6: layihə üzrə müraciət sayı və qəbul faizi (ən azı 1 müraciət)
SELECT p.project_name, count(a.application_id) AS applications,
       count(*) FILTER (WHERE a.status = 'accepted') AS accepted,
       round(100.0 * count(*) FILTER (WHERE a.status = 'accepted') / count(*), 1) AS accept_pct
FROM join_application a
JOIN project_role r ON r.role_id = a.role_id
JOIN project p ON p.project_id = r.project_id
GROUP BY p.project_name
HAVING count(*) >= 1
ORDER BY applications DESC, p.project_name;

-- Q7: mentor üzrə dəstək sorğularının sayı (SUM ilə tamamlanmışların sayı)
SELECT u.full_name AS mentor, count(*) AS requests,
       sum(CASE WHEN sr.status = 'completed' THEN 1 ELSE 0 END) AS completed
FROM support_request sr
JOIN users u ON u.user_id = sr.mentor_user_id
GROUP BY u.full_name
HAVING count(*) >= 1
ORDER BY requests DESC, mentor;

-- ===== 3. ALT SORĞULAR =====

-- Q8 (WHERE IN): hazırda üzv axtaran (recruiting) layihələrin sahibləri
SELECT user_id, full_name FROM users
WHERE user_id IN (SELECT owner_user_id FROM project WHERE status = 'recruiting')
ORDER BY user_id;

-- Q9 (skalyar alt sorğu): bacarıq sayı orta göstəricidən çox olan istifadəçilər
SELECT u.full_name, count(*) AS skills
FROM users u JOIN user_skill us ON us.user_id = u.user_id
GROUP BY u.user_id, u.full_name
HAVING count(*) > (SELECT avg(c) FROM (SELECT count(*) AS c FROM user_skill GROUP BY user_id) t)
ORDER BY skills DESC, u.full_name;

-- Q10 (NOT EXISTS): heç bir müraciət almamış rollar
SELECT p.project_name, r.role_name
FROM project_role r JOIN project p ON p.project_id = r.project_id
WHERE NOT EXISTS (SELECT 1 FROM join_application a WHERE a.role_id = r.role_id)
ORDER BY p.project_name, r.role_name;

-- ===== 4. CTE və PƏNCƏRƏ FUNKSİYALARI =====

-- Q11 (CTE + RANK): hər kateqoriyada layihələrin aktiv üzv sayına görə sıralanması
WITH team AS (
    SELECT p.project_id, p.project_name, p.category_id, count(m.project_member_id) AS members
    FROM project p
    LEFT JOIN project_role r ON r.project_id = p.project_id
    LEFT JOIN project_member m ON m.role_id = r.role_id AND m.membership_status = 'active'
    GROUP BY p.project_id, p.project_name, p.category_id
)
SELECT c.category_name, t.project_name, t.members,
       RANK() OVER (PARTITION BY c.category_name ORDER BY t.members DESC) AS rnk
FROM team t JOIN category c ON c.category_id = t.category_id
ORDER BY t.members DESC, t.project_name
LIMIT 8;

-- Q12 (ROW_NUMBER): hər istifadəçinin ən təcrübəli bacarığı
SELECT full_name, skill_name, years_experience FROM (
    SELECT u.full_name, s.skill_name, us.years_experience,
           ROW_NUMBER() OVER (PARTITION BY u.user_id ORDER BY us.years_experience DESC, s.skill_name) AS rn
    FROM user_skill us JOIN users u ON u.user_id = us.user_id JOIN skill s ON s.skill_id = us.skill_id
) x WHERE rn = 1 ORDER BY years_experience DESC, full_name;

-- ===== 5. PARAMETRLİ SORĞU (Prepared Statement) =====
PREPARE projects_by_status(varchar) AS
    SELECT project_id, project_name, status FROM project WHERE status = $1 ORDER BY project_id;
EXECUTE projects_by_status('recruiting');
DEALLOCATE projects_by_status;

-- ===== 6. İCRA PLANI =====
-- Q13: Q3 sorğusunun planı
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF)
SELECT u.full_name, r.role_name, p.project_name
FROM project_member m JOIN users u ON u.user_id = m.user_id
JOIN project_role r ON r.role_id = m.role_id JOIN project p ON p.project_id = r.project_id
WHERE m.membership_status = 'active';
