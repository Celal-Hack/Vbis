SET search_path TO campus;
-- V1. Cədvəllərin siyahısı
SELECT table_name, table_type FROM information_schema.tables WHERE table_schema = 'campus' ORDER BY table_type, table_name;
-- V2. Hər cədvəldə qeydlərin sayı
SELECT 'users' AS cedvel, count(*) FROM users UNION ALL SELECT 'mentor_profile', count(*) FROM mentor_profile
UNION ALL SELECT 'skill', count(*) FROM skill UNION ALL SELECT 'user_skill', count(*) FROM user_skill
UNION ALL SELECT 'interest', count(*) FROM interest UNION ALL SELECT 'user_interest', count(*) FROM user_interest
UNION ALL SELECT 'category', count(*) FROM category UNION ALL SELECT 'project', count(*) FROM project
UNION ALL SELECT 'project_skill', count(*) FROM project_skill UNION ALL SELECT 'project_role', count(*) FROM project_role
UNION ALL SELECT 'project_member', count(*) FROM project_member UNION ALL SELECT 'join_application', count(*) FROM join_application
UNION ALL SELECT 'support_request', count(*) FROM support_request UNION ALL SELECT 'content_report', count(*) FROM content_report;
-- V3. Məlumatların göstərilməsi
SELECT user_id, full_name, username, account_status, system_role FROM users ORDER BY user_id LIMIT 6;
-- V4. Əlaqələr: layihə, kateqoriya, sahib
SELECT * FROM v_project_overview ORDER BY project_id LIMIT 6;
-- V5. Əlaqələr: layihə komandaları (M:N)
SELECT p.project_name, r.role_name, u.full_name, m.membership_status
FROM project_member m JOIN project_role r USING (role_id) JOIN project p USING (project_id)
JOIN users u ON u.user_id = m.user_id ORDER BY p.project_id, r.role_id, u.user_id LIMIT 8;
-- V6. Açıq yerlər (törəmə qiymət)
SELECT project_name, role_name, slots_total, active_members, open_slots FROM v_role_availability ORDER BY role_id LIMIT 7;
-- V7. Ümumi statistika
SELECT * FROM v_platform_stats;

-- Aşağıdakı 10 əmr QƏSDƏN xəta verməlidir
-- N1. UNIQUE: təkrar e-poçt
INSERT INTO users (full_name, username, email, password_hash) VALUES ('Test', 'test_u', 'tural_a@example.com', 'x');
-- N2. NOT NULL: adsız layihə
INSERT INTO project (owner_user_id, category_id, description) VALUES (2, 1, 'x');
-- N3. FOREIGN KEY: mövcud olmayan kateqoriya
INSERT INTO project (owner_user_id, category_id, project_name, description) VALUES (2, 999, 'X', 'x');
-- N4. CHECK: yer sayı 0
INSERT INTO project_role (project_id, role_name, slots_total) VALUES (1, 'Tester', 0);
-- N5. CHECK: mentorluq sorğusu mentorsuz
INSERT INTO support_request (requester_user_id, support_type, description) VALUES (2, 'mentorship', 'x');
-- N6. CHECK: bildirişdə iki hədəf
INSERT INTO content_report (reporter_user_id, reported_user_id, project_id, reason) VALUES (2, 3, 1, 'x');
-- N7. Partial UNIQUE: ikinci gözləyən müraciət
INSERT INTO join_application (role_id, applicant_user_id) VALUES (7, 8);
-- N8. TRIGGER: dolu rola yeni üzv
INSERT INTO project_member (role_id, user_id) VALUES (2, 5);
-- N9. TRIGGER: kənar şəxsin qərar verməsi
UPDATE join_application SET status = 'accepted', reviewed_by = 10, reviewed_at = now() WHERE application_id = 13;
-- N10. ON DELETE RESTRICT: tarixçəsi olan istifadəçi
DELETE FROM users WHERE user_id = 2;
