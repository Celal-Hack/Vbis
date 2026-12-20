-- Campus Online — test məlumatları (bütün şəxslər və məlumatlar uydurmadır)
-- schema.sql-dən sonra, boş cədvəllər üzərində işə salın (ID-lər 1-dən başlamalıdır).

BEGIN;
SET search_path TO campus;

INSERT INTO users (full_name, username, email, password_hash, bio, joined_at, account_status, system_role) VALUES
    ('Aysel Quliyeva', 'aysel_q', 'aysel_q@example.com', '$2b$12$NUMUNE_HASH_01', 'Platforma administratoru', '2026-01-06 10:00+04', 'active', 'admin'),
    ('Tural Əliyev', 'tural_a', 'tural_a@example.com', '$2b$12$NUMUNE_HASH_02', 'Backend proqramlaşdırma ilə maraqlanıram', '2026-01-07 10:00+04', 'active', 'member'),
    ('Nigar Həsənova', 'nigar_h', 'nigar_h@example.com', '$2b$12$NUMUNE_HASH_03', 'UI/UX dizayner', '2026-02-08 10:00+04', 'active', 'member'),
    ('Rəşad Kərimov', 'rashad_k', 'rashad_k@example.com', '$2b$12$NUMUNE_HASH_04', 'Data analitikası', '2026-02-09 10:00+04', 'active', 'member'),
    ('Leyla Abbasova', 'leyla_a', 'leyla_a@example.com', '$2b$12$NUMUNE_HASH_05', 'Mobil tətbiq tərtibatçısı', '2026-02-10 10:00+04', 'active', 'member'),
    ('Elvin Məmmədli', 'elvin_m', 'elvin_m@example.com', '$2b$12$NUMUNE_HASH_06', 'Robototexnika həvəskarı', '2026-03-11 10:00+04', 'active', 'member'),
    ('Günel İsmayılova', 'gunel_i', 'gunel_i@example.com', '$2b$12$NUMUNE_HASH_07', 'Marketinq və kontent', '2026-03-12 10:00+04', 'active', 'member'),
    ('Orxan Səfərov', 'orxan_s', 'orxan_s@example.com', '$2b$12$NUMUNE_HASH_08', 'DevOps öyrənirəm', '2026-03-13 10:00+04', 'active', 'member'),
    ('Səbinə Rzayeva', 'sabina_r', 'sabina_r@example.com', '$2b$12$NUMUNE_HASH_09', 'Süni intellekt tədqiqatı', '2026-04-14 10:00+04', 'active', 'member'),
    ('Kamran Hüseynov', 'kamran_h', 'kamran_h@example.com', '$2b$12$NUMUNE_HASH_10', 'Kibertəhlükəsizlik', '2026-04-15 10:00+04', 'active', 'member'),
    ('Fidan Nəsirova', 'fidan_n', 'fidan_n@example.com', '$2b$12$NUMUNE_HASH_11', NULL, '2026-04-16 10:00+04', 'active', 'member'),
    ('Murad Vəliyev', 'murad_v', 'murad_v@example.com', '$2b$12$NUMUNE_HASH_12', 'Keçmiş üzv', '2026-05-17 10:00+04', 'deactivated', 'member');

INSERT INTO skill (skill_name, skill_description) VALUES
    ('Python', 'Python proqramlaşdırma'),
    ('SQL', 'Relyasiya bazaları və sorğular'),
    ('JavaScript', 'Veb proqramlaşdırma'),
    ('UI/UX Design', 'İnterfeys dizaynı'),
    ('Data Analysis', 'Verilənlərin təhlili'),
    ('Flutter', 'Mobil tətbiq tərtibatı'),
    ('Machine Learning', 'Maşın öyrənməsi'),
    ('Arduino', 'Mikrokontrollerlər'),
    ('Docker', 'Konteynerləşdirmə'),
    ('Cybersecurity', 'Təhlükəsizlik əsasları'),
    ('Marketing', 'Rəqəmsal marketinq'),
    ('Project Management', 'Layihə idarəetməsi');

INSERT INTO interest (interest_name) VALUES
    ('Süni intellekt'),
    ('Veb tərtibat'),
    ('Mobil tətbiqlər'),
    ('Robototexnika'),
    ('Ekologiya'),
    ('Təhsil texnologiyaları'),
    ('Startaplar'),
    ('Kibertəhlükəsizlik'),
    ('Dizayn'),
    ('Açıq mənbə');

INSERT INTO category (category_name) VALUES
    ('Təhsil'),
    ('Ekologiya'),
    ('Sağlamlıq'),
    ('Robototexnika'),
    ('Veb platforma'),
    ('Mobil tətbiq'),
    ('Data və AI'),
    ('Təhlükəsizlik'),
    ('Sosial təşəbbüs'),
    ('Mədəniyyət');

INSERT INTO mentor_profile (user_id, headline, is_available, activated_at) VALUES
    (1, 'Layihə idarəetməsi mentoru', TRUE, '2026-05-01 12:00+04'),
    (2, 'Python və SQL mentoru', TRUE, '2026-05-01 12:00+04'),
    (3, 'UI/UX mentoru', TRUE, '2026-05-01 12:00+04'),
    (4, 'Data analitikası mentoru', TRUE, '2026-05-01 12:00+04'),
    (5, 'Flutter mentoru', FALSE, '2026-05-01 12:00+04'),
    (6, 'Arduino mentoru', TRUE, '2026-05-01 12:00+04'),
    (7, 'Marketinq mentoru', TRUE, '2026-05-01 12:00+04'),
    (8, 'Docker mentoru', TRUE, '2026-05-01 12:00+04'),
    (9, 'Maşın öyrənməsi mentoru', TRUE, '2026-05-01 12:00+04'),
    (10, 'Təhlükəsizlik mentoru', FALSE, '2026-05-01 12:00+04');

INSERT INTO user_skill (user_id, skill_id, proficiency_level, years_experience, can_mentor) VALUES
    (1, 12, 'expert', 5, TRUE),
    (1, 2, 'advanced', 4, FALSE),
    (2, 1, 'expert', 4, TRUE),
    (2, 2, 'advanced', 3, TRUE),
    (3, 4, 'expert', 4, TRUE),
    (3, 3, 'intermediate', 1.5, FALSE),
    (4, 5, 'advanced', 3, TRUE),
    (4, 2, 'advanced', 2.5, FALSE),
    (5, 6, 'advanced', 3, TRUE),
    (5, 3, 'intermediate', 2, FALSE),
    (6, 8, 'expert', 5, TRUE),
    (6, 1, 'intermediate', 1, FALSE),
    (7, 11, 'advanced', 3, TRUE),
    (8, 9, 'advanced', 2, TRUE),
    (8, 1, 'intermediate', 1.5, FALSE),
    (9, 7, 'expert', 4, TRUE),
    (9, 1, 'advanced', 3, FALSE),
    (10, 10, 'expert', 5, TRUE),
    (11, 3, 'beginner', 0.5, FALSE),
    (11, 4, 'intermediate', 1, FALSE),
    (12, 2, 'intermediate', 1, FALSE);

INSERT INTO user_interest (user_id, interest_id) VALUES
    (1, 7),
    (2, 2),
    (2, 10),
    (3, 9),
    (3, 6),
    (4, 1),
    (4, 5),
    (5, 3),
    (6, 4),
    (7, 7),
    (8, 10),
    (8, 2),
    (9, 1),
    (9, 6),
    (10, 8),
    (11, 2),
    (11, 9),
    (12, 5);

INSERT INTO project (owner_user_id, category_id, project_name, description, status, created_at, updated_at) VALUES
    (2, 1, 'Kampus Kitab Mübadiləsi', 'Tələbələr arasında dərslik mübadiləsi platforması', 'active', '2026-09-01 09:00+04', '2026-09-01 09:00+04'),
    (4, 2, 'Yaşıl Kampus', 'Tullantı çeşidləmə statistikasının təhlili', 'recruiting', '2026-09-02 09:00+04', '2026-09-02 09:00+04'),
    (5, 6, 'Dərs Cədvəli Tətbiqi', 'Dərs və imtahan cədvəli üçün mobil tətbiq', 'active', '2026-09-03 09:00+04', '2026-09-03 09:00+04'),
    (6, 4, 'Xətt İzləyən Robot', 'Arduino əsaslı yarış robotu', 'active', '2026-09-04 09:00+04', '2026-09-04 09:00+04'),
    (9, 7, 'AI Tədris Köməkçisi', 'Mühazirə materialları üzrə sual-cavab sistemi', 'recruiting', '2026-09-05 09:00+04', '2026-09-05 09:00+04'),
    (3, 5, 'Tələbə Portfolio', 'Portfolio yaratmaq üçün veb platforma', 'recruiting', '2026-09-06 09:00+04', '2026-09-06 09:00+04'),
    (10, 8, 'Təhlükəsiz Şifrə Təlimi', 'Şifrə gigiyenası üzrə interaktiv təlim', 'idea', '2026-09-07 09:00+04', '2026-09-07 09:00+04'),
    (7, 9, 'Könüllü Xəritəsi', 'Könüllülük imkanlarının vahid siyahısı', 'paused', '2026-09-08 09:00+04', '2026-09-08 09:00+04'),
    (8, 5, 'Server Monitorinqi', 'Kampus serverləri üçün monitorinq paneli', 'active', '2026-09-09 09:00+04', '2026-09-09 09:00+04'),
    (2, 3, 'Sağlam Vərdiş', 'Sağlam vərdişləri izləmə tətbiqi', 'idea', '2026-09-10 09:00+04', '2026-09-10 09:00+04'),
    (4, 10, 'Yerli İrs Arxivi', 'Yerli mədəni irs materiallarının rəqəmsal arxivi', 'completed', '2026-09-11 09:00+04', '2026-09-11 09:00+04'),
    (11, 1, 'Onlayn Viktorina', 'Dərslər üzrə viktorina platforması', 'recruiting', '2026-09-12 09:00+04', '2026-09-12 09:00+04');

INSERT INTO project_skill (project_id, skill_id) VALUES
    (1, 2),
    (1, 3),
    (2, 5),
    (2, 1),
    (3, 6),
    (3, 4),
    (4, 8),
    (4, 1),
    (5, 7),
    (5, 1),
    (6, 3),
    (6, 4),
    (7, 10),
    (8, 11),
    (8, 3),
    (9, 9),
    (9, 1),
    (10, 6),
    (11, 2),
    (11, 12),
    (12, 3),
    (12, 2);

INSERT INTO project_role (project_id, role_name, description, slots_total) VALUES
    (1, 'Backend Developer', 'Backend Developer vəzifəsi', 2),
    (1, 'UI Designer', 'UI Designer vəzifəsi', 1),
    (2, 'Data Analyst', 'Data Analyst vəzifəsi', 2),
    (3, 'Flutter Developer', 'Flutter Developer vəzifəsi', 2),
    (3, 'UI Designer', 'UI Designer vəzifəsi', 1),
    (4, 'Electronics Engineer', 'Electronics Engineer vəzifəsi', 1),
    (5, 'ML Engineer', 'ML Engineer vəzifəsi', 2),
    (6, 'Frontend Developer', 'Frontend Developer vəzifəsi', 2),
    (7, 'Security Reviewer', 'Security Reviewer vəzifəsi', 1),
    (8, 'Content Manager', 'Content Manager vəzifəsi', 1),
    (9, 'DevOps Engineer', 'DevOps Engineer vəzifəsi', 1),
    (10, 'Mobile Developer', 'Mobile Developer vəzifəsi', 1),
    (11, 'Researcher', 'Researcher vəzifəsi', 3),
    (12, 'Frontend Developer', 'Frontend Developer vəzifəsi', 1),
    (12, 'Database Developer', 'Database Developer vəzifəsi', 1);

INSERT INTO project_member (role_id, user_id, joined_at, membership_status) VALUES
    (1, 4, '2026-10-10 14:00+04', 'active'),
    (1, 8, '2026-10-10 14:00+04', 'active'),
    (2, 3, '2026-10-10 14:00+04', 'active'),
    (3, 9, '2026-10-10 14:00+04', 'active'),
    (4, 2, '2026-10-10 14:00+04', 'active'),
    (4, 11, '2026-10-10 14:00+04', 'left'),
    (5, 3, '2026-10-10 14:00+04', 'active'),
    (6, 2, '2026-10-10 14:00+04', 'active'),
    (7, 4, '2026-10-10 14:00+04', 'active'),
    (8, 11, '2026-10-10 14:00+04', 'active'),
    (10, 12, '2026-10-10 14:00+04', 'removed'),
    (11, 10, '2026-10-10 14:00+04', 'active'),
    (13, 7, '2026-10-10 14:00+04', 'active'),
    (13, 12, '2026-10-10 14:00+04', 'left'),
    (15, 2, '2026-10-10 14:00+04', 'active');

INSERT INTO join_application (role_id, applicant_user_id, reviewed_by, message, status, submitted_at, reviewed_at) VALUES
    (1, 4, 2, 'Bu rolda komandaya qoşulmaq istəyirəm.', 'accepted', '2026-10-01 11:00+04', '2026-10-05 16:00+04'),
    (1, 8, 2, 'Bu rolda komandaya qoşulmaq istəyirəm.', 'accepted', '2026-10-01 11:00+04', '2026-10-05 16:00+04'),
    (2, 3, 2, 'Bu rolda komandaya qoşulmaq istəyirəm.', 'accepted', '2026-10-01 11:00+04', '2026-10-05 16:00+04'),
    (3, 9, 4, 'Bu rolda komandaya qoşulmaq istəyirəm.', 'accepted', '2026-10-01 11:00+04', '2026-10-05 16:00+04'),
    (4, 2, 5, 'Bu rolda komandaya qoşulmaq istəyirəm.', 'accepted', '2026-10-01 11:00+04', '2026-10-05 16:00+04'),
    (5, 3, 5, 'Bu rolda komandaya qoşulmaq istəyirəm.', 'accepted', '2026-10-01 11:00+04', '2026-10-05 16:00+04'),
    (6, 2, 6, 'Bu rolda komandaya qoşulmaq istəyirəm.', 'accepted', '2026-10-01 11:00+04', '2026-10-05 16:00+04'),
    (7, 4, 9, 'Bu rolda komandaya qoşulmaq istəyirəm.', 'accepted', '2026-10-01 11:00+04', '2026-10-05 16:00+04'),
    (8, 11, 3, 'Bu rolda komandaya qoşulmaq istəyirəm.', 'accepted', '2026-10-01 11:00+04', '2026-10-05 16:00+04'),
    (11, 10, 1, 'Bu rolda komandaya qoşulmaq istəyirəm.', 'accepted', '2026-10-01 11:00+04', '2026-10-05 16:00+04'),
    (15, 2, 11, 'Bu rolda komandaya qoşulmaq istəyirəm.', 'accepted', '2026-10-01 11:00+04', '2026-10-05 16:00+04'),
    (3, 7, 4, 'Bu rolda komandaya qoşulmaq istəyirəm.', 'rejected', '2026-10-01 11:00+04', '2026-10-05 16:00+04'),
    (7, 8, NULL, 'Bu rolda komandaya qoşulmaq istəyirəm.', 'pending', '2026-10-01 11:00+04', NULL),
    (8, 5, NULL, 'Bu rolda komandaya qoşulmaq istəyirəm.', 'pending', '2026-10-01 11:00+04', NULL),
    (14, 6, NULL, 'Bu rolda komandaya qoşulmaq istəyirəm.', 'pending', '2026-10-01 11:00+04', NULL);

INSERT INTO support_request (requester_user_id, mentor_user_id, project_id, support_type, description, status, created_at, resolved_at) VALUES
    (2, 1, 1, 'mentorship', 'Komanda planlaşdırması üzrə məsləhət', 'completed', '2026-11-02 10:00+04', '2026-11-20 18:00+04'),
    (4, 9, 2, 'mentorship', 'Təsnifat modeli seçimi', 'accepted', '2026-11-02 10:00+04', NULL),
    (5, 3, 3, 'mentorship', 'Mobil interfeys rəyi', 'pending', '2026-11-02 10:00+04', NULL),
    (6, 2, 4, 'mentorship', 'Sensor kodunun yazılması', 'completed', '2026-11-02 10:00+04', '2026-11-20 18:00+04'),
    (9, 2, 5, 'mentorship', 'Python API arxitekturası', 'accepted', '2026-11-02 10:00+04', NULL),
    (3, NULL, 6, 'feedback', 'Portfolio prototipinə rəy', 'pending', '2026-11-02 10:00+04', NULL),
    (10, NULL, 7, 'technical', 'Test mühitinin qurulması', 'rejected', '2026-11-02 10:00+04', '2026-11-20 18:00+04'),
    (7, 4, 8, 'mentorship', 'İştirak statistikasının təhlili', 'pending', '2026-11-02 10:00+04', NULL),
    (8, 6, NULL, 'mentorship', 'Elektronika əsasları', 'accepted', '2026-11-02 10:00+04', NULL),
    (11, 8, 12, 'mentorship', 'Konteyner quraşdırılması', 'pending', '2026-11-02 10:00+04', NULL),
    (2, NULL, 10, 'consultation', 'Tətbiq ideyasının müzakirəsi', 'pending', '2026-11-02 10:00+04', NULL),
    (4, 7, 11, 'mentorship', 'Arxivin təqdimatı', 'completed', '2026-11-02 10:00+04', '2026-11-20 18:00+04');

INSERT INTO content_report (reporter_user_id, reported_user_id, project_id, reviewed_by, reason, status, created_at, reviewed_at) VALUES
    (2, 12, NULL, 1, 'Uyğunsuz mesaj', 'resolved', '2026-11-10 12:00+04', '2026-11-12 12:00+04'),
    (3, NULL, 8, 1, 'Köhnəlmiş və yanıltıcı məlumat', 'dismissed', '2026-11-10 12:00+04', '2026-11-12 12:00+04'),
    (4, 12, NULL, 1, 'Spam xarakterli paylaşım', 'resolved', '2026-11-10 12:00+04', '2026-11-12 12:00+04'),
    (5, NULL, 10, NULL, 'Təkrar layihə', 'pending', '2026-11-10 12:00+04', NULL),
    (6, 11, NULL, 1, 'Yanlış profil məlumatı', 'dismissed', '2026-11-10 12:00+04', '2026-11-12 12:00+04'),
    (7, NULL, 7, NULL, 'Riskli məzmun ola bilər', 'pending', '2026-11-10 12:00+04', NULL),
    (8, 12, NULL, 1, 'Təhqiramiz ifadə', 'resolved', '2026-11-10 12:00+04', '2026-11-12 12:00+04'),
    (9, NULL, 12, NULL, 'Mənbəsiz material', 'pending', '2026-11-10 12:00+04', NULL),
    (10, 7, NULL, NULL, 'Reklam xarakterli mesaj', 'pending', '2026-11-10 12:00+04', NULL),
    (11, NULL, 6, 1, 'Şəkillərin mənbəyi göstərilməyib', 'resolved', '2026-11-10 12:00+04', '2026-11-12 12:00+04');

COMMIT;
