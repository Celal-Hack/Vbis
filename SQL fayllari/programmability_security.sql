-- Campus Online — Milestone 4: VIEW, FUNCTION/PROCEDURE, TRIGGER, TRANSACTION, INDEX, ROLE
-- Milestone 3-ün schema.sql və insert.sql faylları icra edildikdən sonra işə salın (superuser/sahib kimi).
-- Qeyd: bu skript test məlumatlarını dəyişir (müraciətlər qəbul edilir), ona görə bir dəfə icra edin.
SET search_path TO campus;

-- ===================== 1. AUDIT CƏDVƏLİ VƏ TRIGGER-LƏR =====================
-- @@ 1. Audit jurnalı
CREATE TABLE audit_log (
    log_id      BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    table_name  VARCHAR(40)  NOT NULL,
    record_id   INTEGER,
    action_type VARCHAR(10)  NOT NULL CHECK (action_type IN ('INSERT','UPDATE','DELETE')),
    old_data    JSONB,
    new_data    JSONB,
    changed_by  VARCHAR(60)  NOT NULL DEFAULT session_user,
    action_time TIMESTAMPTZ  NOT NULL DEFAULT now()
);

-- Ümumi audit trigger funksiyası: birinci arqument PK sütununun adıdır
CREATE OR REPLACE FUNCTION fn_audit_row() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = campus AS $$
DECLARE v_old JSONB := CASE WHEN TG_OP <> 'INSERT' THEN to_jsonb(OLD) END;
        v_new JSONB := CASE WHEN TG_OP <> 'DELETE' THEN to_jsonb(NEW) END;
BEGIN
    IF TG_OP = 'UPDATE' AND v_old IS NOT DISTINCT FROM v_new THEN
        RETURN NEW;
    END IF;
    INSERT INTO audit_log (table_name, record_id, action_type, old_data, new_data)
    VALUES (TG_TABLE_NAME, (COALESCE(v_new, v_old) ->> TG_ARGV[0])::INT, TG_OP, v_old, v_new);
    RETURN COALESCE(NEW, OLD);
END $$;

CREATE TRIGGER trg_audit_application
    AFTER INSERT OR UPDATE OF status OR DELETE ON join_application
    FOR EACH ROW EXECUTE FUNCTION fn_audit_row('application_id');
CREATE TRIGGER trg_audit_project
    AFTER INSERT OR UPDATE OF status OR DELETE ON project
    FOR EACH ROW EXECUTE FUNCTION fn_audit_row('project_id');
CREATE TRIGGER trg_audit_member
    AFTER INSERT OR UPDATE OF membership_status OR DELETE ON project_member
    FOR EACH ROW EXECUTE FUNCTION fn_audit_row('project_member_id');

-- ===================== 2. FUNKSİYALAR VƏ PROSEDUR =====================
-- @@ 2. Funksiyalar və prosedur
-- Layihənin doluluq faizi (aktiv üzvlər / ümumi yer).
-- SECURITY DEFINER: report_viewer cədvəllərə birbaşa çıxışı olmadan view vasitəsilə istifadə edə bilsin
CREATE OR REPLACE FUNCTION fn_project_fill_rate(p_project_id INT) RETURNS NUMERIC
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = campus AS $$
    SELECT round(100.0 * (SELECT count(*) FROM project_member m JOIN project_role r USING (role_id)
                          WHERE r.project_id = p_project_id AND m.membership_status = 'active')
                 / NULLIF((SELECT sum(slots_total) FROM project_role WHERE project_id = p_project_id), 0), 1);
$$;

-- İstifadəçiyə uyğun layihələr: bacarıq üst-üstə düşməsi və boş yer olan layihələr
CREATE OR REPLACE FUNCTION fn_recommend_projects(p_user_id INT)
RETURNS TABLE (out_project_id INT, out_project_name VARCHAR, out_matching_skills BIGINT, out_open_slots BIGINT)
LANGUAGE sql STABLE AS $$
    SELECT p.project_id, p.project_name,
           count(*) AS matching_skills,
           (SELECT coalesce(sum(r.slots_total), 0) FROM project_role r WHERE r.project_id = p.project_id)
         - (SELECT count(*) FROM project_member m JOIN project_role r USING (role_id)
            WHERE r.project_id = p.project_id AND m.membership_status = 'active') AS open_slots
    FROM project p
    JOIN project_skill ps ON ps.project_id = p.project_id
    JOIN user_skill us ON us.skill_id = ps.skill_id AND us.user_id = p_user_id
    WHERE p.status IN ('recruiting','active') AND p.owner_user_id <> p_user_id
      AND NOT EXISTS (SELECT 1 FROM project_member m JOIN project_role r USING (role_id)
                      WHERE r.project_id = p.project_id AND m.user_id = p_user_id AND m.membership_status = 'active')
    GROUP BY p.project_id, p.project_name
    HAVING (SELECT coalesce(sum(r.slots_total), 0) FROM project_role r WHERE r.project_id = p.project_id)
         > (SELECT count(*) FROM project_member m JOIN project_role r USING (role_id)
            WHERE r.project_id = p.project_id AND m.membership_status = 'active')
    ORDER BY matching_skills DESC, p.project_id;
$$;

-- Müraciətə qərar: statusu dəyişir və qəbul halında üzv əlavə edir (vahid atomik əməliyyat)
CREATE OR REPLACE PROCEDURE sp_review_application(p_application_id INT, p_reviewer_id INT, p_decision VARCHAR)
LANGUAGE plpgsql AS $$
DECLARE v_app join_application%ROWTYPE;
BEGIN
    IF p_decision NOT IN ('accepted','rejected') THEN
        RAISE EXCEPTION 'Qərar yalnız accepted və ya rejected ola bilər: %', p_decision;
    END IF;
    SELECT * INTO v_app FROM join_application WHERE application_id = p_application_id FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Müraciət tapılmadı: %', p_application_id;
    END IF;
    IF v_app.status <> 'pending' THEN
        RAISE EXCEPTION 'Müraciət artıq baxılıb (status: %)', v_app.status;
    END IF;
    UPDATE join_application
       SET status = p_decision, reviewed_by = p_reviewer_id, reviewed_at = now()
     WHERE application_id = p_application_id;          -- trigger qərar verənin icazəsini yoxlayır
    IF p_decision = 'accepted' THEN
        INSERT INTO project_member (role_id, user_id) VALUES (v_app.role_id, v_app.applicant_user_id)
        ON CONFLICT (role_id, user_id)
        DO UPDATE SET membership_status = 'active', joined_at = now();   -- trigger yer limitini yoxlayır
    END IF;
    RAISE NOTICE 'Müraciət % üçün qərar: %', p_application_id, p_decision;
END $$;

-- ===================== 3. VIEW-LAR =====================
-- @@ 3. View-lar
-- Analitik hesabat: layihə dashboard-u
CREATE OR REPLACE VIEW vw_project_dashboard AS
SELECT p.project_id, p.project_name, c.category_name, u.full_name AS owner_name, p.status,
       (SELECT count(*) FROM project_role r WHERE r.project_id = p.project_id) AS roles_count,
       (SELECT coalesce(sum(r.slots_total), 0) FROM project_role r WHERE r.project_id = p.project_id) AS total_slots,
       (SELECT count(*) FROM project_member m JOIN project_role r USING (role_id)
         WHERE r.project_id = p.project_id AND m.membership_status = 'active') AS active_members,
       fn_project_fill_rate(p.project_id) AS fill_pct,
       (SELECT count(*) FROM join_application a JOIN project_role r USING (role_id)
         WHERE r.project_id = p.project_id) AS applications,
       (SELECT count(*) FROM join_application a JOIN project_role r USING (role_id)
         WHERE r.project_id = p.project_id AND a.status = 'pending') AS pending_applications
FROM project p
JOIN category c ON c.category_id = p.category_id
JOIN users u ON u.user_id = p.owner_user_id;

-- Təhlükəsizlik view-u: e-poçt, parol hash-i və hesab statusu gizlədilib
CREATE OR REPLACE VIEW vw_public_user_directory AS
SELECT u.user_id, u.full_name, u.username, u.bio, u.joined_at,
       (mp.user_id IS NOT NULL) AS is_mentor,
       (SELECT string_agg(s.skill_name, ', ' ORDER BY s.skill_name)
          FROM user_skill us JOIN skill s ON s.skill_id = us.skill_id WHERE us.user_id = u.user_id) AS skills
FROM users u
LEFT JOIN mentor_profile mp ON mp.user_id = u.user_id
WHERE u.account_status = 'active';

-- Materialized view (bonus): bacarıqlara tələbat; REFRESH ilə yenilənir
CREATE MATERIALIZED VIEW mv_skill_demand AS
SELECT s.skill_id, s.skill_name,
       (SELECT count(*) FROM user_skill us WHERE us.skill_id = s.skill_id) AS users_with_skill,
       (SELECT count(*) FROM user_skill us WHERE us.skill_id = s.skill_id AND us.can_mentor) AS mentors,
       (SELECT count(*) FROM project_skill ps WHERE ps.skill_id = s.skill_id) AS projects_requiring
FROM skill s;
CREATE UNIQUE INDEX uq_mv_skill_demand ON mv_skill_demand (skill_id);

-- @@ 3.1 vw_project_dashboard üzərindən SELECT
SELECT project_name, status, total_slots, active_members, fill_pct, applications, pending_applications
FROM vw_project_dashboard ORDER BY project_id;
-- @@ 3.2 vw_public_user_directory üzərindən SELECT
SELECT user_id, full_name, username, is_mentor, skills FROM vw_public_user_directory ORDER BY user_id LIMIT 6;
-- @@ 3.3 mv_skill_demand üzərindən SELECT
SELECT skill_name, users_with_skill, mentors, projects_requiring FROM mv_skill_demand ORDER BY users_with_skill DESC, skill_name LIMIT 5;
-- @@ 3.4 Materialized view-un yenilənməsi (dəyişiklik ROLLBACK ilə geri qaytarılır)
BEGIN;
INSERT INTO user_skill (user_id, skill_id) VALUES (12, 10);
SELECT 'REFRESH-dən əvvəl' AS vəziyyət, skill_name, users_with_skill FROM mv_skill_demand WHERE skill_name = 'Cybersecurity';
REFRESH MATERIALIZED VIEW mv_skill_demand;
SELECT 'REFRESH-dən sonra' AS vəziyyət, skill_name, users_with_skill FROM mv_skill_demand WHERE skill_name = 'Cybersecurity';
ROLLBACK;
REFRESH MATERIALIZED VIEW mv_skill_demand;

-- ===================== 4. FUNKSİYA/PROSEDUR/TRIGGER NÜMAYİŞİ =====================
-- @@ 4.1 fn_project_fill_rate və fn_recommend_projects
SELECT project_id, project_name, fn_project_fill_rate(project_id) AS fill_pct FROM project WHERE project_id IN (1,2,3,7) ORDER BY 1;
SELECT * FROM fn_recommend_projects(8);
-- @@ 4.2 sp_review_application: qəbul (müraciət 14) və rədd (müraciət 15)
CALL sp_review_application(14, 3, 'accepted');
CALL sp_review_application(15, 1, 'rejected');
SELECT application_id, status, reviewed_by FROM join_application WHERE application_id IN (14,15) ORDER BY 1;
SELECT m.project_member_id, m.role_id, m.user_id, m.membership_status FROM project_member m WHERE m.role_id = 8 ORDER BY 1;
-- @@ 4.3 Prosedurun xəta halları
CALL sp_review_application(14, 3, 'accepted');
CALL sp_review_application(13, 10, 'accepted');
CALL sp_review_application(13, 9, 'maybe');
-- @@ 4.4 Audit jurnalı (trigger-lərin yazdığı qeydlər)
SELECT log_id, table_name, record_id, action_type,
       old_data ->> 'status' AS old_status, new_data ->> 'status' AS new_status, changed_by
FROM audit_log ORDER BY log_id;

-- ===================== 5. TRANZAKSİYALAR (ACID) =====================
-- @@ 5.1 Ssenari A: qəbul + üzv əlavəsi, sonra ROLLBACK (baza əvvəlki vəziyyətə qayıdır)
BEGIN;
UPDATE join_application SET status = 'accepted', reviewed_by = 9, reviewed_at = now() WHERE application_id = 13;
INSERT INTO project_member (role_id, user_id) VALUES (7, 8);
SELECT 'tranzaksiya daxilində' AS vəziyyət, a.status, (SELECT count(*) FROM project_member WHERE role_id = 7 AND membership_status = 'active') AS active_in_role7
FROM join_application a WHERE a.application_id = 13;
ROLLBACK;
SELECT 'ROLLBACK-dən sonra' AS vəziyyət, a.status, (SELECT count(*) FROM project_member WHERE role_id = 7 AND membership_status = 'active') AS active_in_role7
FROM join_application a WHERE a.application_id = 13;
-- @@ 5.2 Ssenari B: SAVEPOINT — xətalı addım geri qaytarılır, əvvəlki addım COMMIT olunur
BEGIN;
UPDATE project SET status = 'active' WHERE project_id = 5;
SAVEPOINT sp_member;
INSERT INTO project_member (role_id, user_id) VALUES (2, 5);   -- rol 2 doludur: trigger xəta verir
ROLLBACK TO SAVEPOINT sp_member;
SELECT 'ROLLBACK TO SAVEPOINT-dən sonra' AS vəziyyət, status FROM project WHERE project_id = 5;
COMMIT;
SELECT 'COMMIT-dən sonra' AS vəziyyət, status, (SELECT count(*) FROM project_member WHERE role_id = 2 AND membership_status = 'active') AS active_in_role2
FROM project WHERE project_id = 5;

-- @@ 5.3 Audit: COMMIT olunmuş layihə dəyişikliyi
SELECT log_id, table_name, record_id, action_type, old_data ->> 'status' AS old_status, new_data ->> 'status' AS new_status
FROM audit_log WHERE table_name = 'project' ORDER BY log_id;

-- ===================== 6. İNDEKSLƏŞDİRMƏ VƏ EXPLAIN ANALYZE =====================
-- @@ 6.1 Yük testi: ayrıca perf sxemində 500 000 sətirlik müraciət cədvəli
CREATE SCHEMA perf;
CREATE TABLE perf.application_load AS
SELECT g AS application_id,
       1 + (g::BIGINT * 7919) % 100000 AS applicant_user_id,
       1 + g % 15 AS role_id,
       (ARRAY['pending','accepted','rejected'])[1 + g % 3] AS status,
       now() - (g % 365) * interval '1 day' AS submitted_at
FROM generate_series(1, 500000) g;
ALTER TABLE perf.application_load ADD PRIMARY KEY (application_id);
ANALYZE perf.application_load;
SET max_parallel_workers_per_gather = 0;
-- @@ 6.2 İndeksdən ƏVVƏL
EXPLAIN (ANALYZE, BUFFERS OFF)
SELECT * FROM perf.application_load WHERE applicant_user_id = 4242 AND status = 'pending';
-- @@ 6.3 İndeksin yaradılması
CREATE INDEX idx_perf_applicant ON perf.application_load (applicant_user_id);
ANALYZE perf.application_load;
-- @@ 6.4 İndeksdən SONRA
EXPLAIN (ANALYZE, BUFFERS OFF)
SELECT * FROM perf.application_load WHERE applicant_user_id = 4242 AND status = 'pending';
RESET max_parallel_workers_per_gather;
DROP SCHEMA perf CASCADE;

-- ===================== 7. ROLLAR VƏ İCAZƏLƏR (ən az səlahiyyət) =====================
-- @@ 7.1 Rolların yaradılması
DO $$ BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'report_viewer') THEN
        CREATE ROLE report_viewer LOGIN PASSWORD 'Report#2026';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'app_user') THEN
        CREATE ROLE app_user LOGIN PASSWORD 'App#2026';
    END IF;
END $$;

REVOKE ALL ON ALL TABLES IN SCHEMA campus FROM PUBLIC;
REVOKE EXECUTE ON ALL FUNCTIONS IN SCHEMA campus FROM PUBLIC;
REVOKE EXECUTE ON ALL PROCEDURES IN SCHEMA campus FROM PUBLIC;
GRANT USAGE ON SCHEMA campus TO report_viewer, app_user;

-- report_viewer: yalnız hesabat view-larını oxuyur
GRANT SELECT ON vw_project_dashboard, vw_public_user_directory, mv_skill_demand,
                v_platform_stats, v_role_availability, v_project_overview TO report_viewer;
-- View içində çağırılan funksiyaya EXECUTE hüququ view-dan istifadə edənə də verilməlidir (view sahibinə yox)
GRANT EXECUTE ON FUNCTION fn_project_fill_rate(INT) TO report_viewer;

-- app_user: tətbiqin gündəlik əməliyyatları (silmək hüququ yoxdur; parol hash-inə çıxış yoxdur)
GRANT SELECT (user_id, full_name, username, email, bio, joined_at, account_status, system_role) ON users TO app_user;
GRANT UPDATE (full_name, bio) ON users TO app_user;
GRANT SELECT ON skill, interest, category, mentor_profile, user_skill, user_interest,
                project, project_skill, project_role, project_member, join_application,
                support_request, vw_project_dashboard, vw_public_user_directory TO app_user;
GRANT INSERT, UPDATE ON project, project_role, project_member, join_application, support_request TO app_user;
GRANT INSERT, UPDATE ON user_skill, user_interest, project_skill TO app_user;
GRANT INSERT ON content_report TO app_user;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA campus TO app_user;
GRANT EXECUTE ON PROCEDURE sp_review_application(INT, INT, VARCHAR) TO app_user;
GRANT EXECUTE ON FUNCTION fn_project_fill_rate(INT), fn_recommend_projects(INT) TO app_user;
REVOKE DELETE, TRUNCATE ON ALL TABLES IN SCHEMA campus FROM app_user, report_viewer;

-- Row-Level Security (bonus): app_user yalnız öz dəstək sorğularını (sorğu göndərən və ya mentor kimi) görür
ALTER TABLE support_request ENABLE ROW LEVEL SECURITY;
CREATE POLICY sr_own_rows ON support_request TO app_user
    USING      (requester_user_id = nullif(current_setting('app.current_user_id', true), '')::INT
             OR mentor_user_id    = nullif(current_setting('app.current_user_id', true), '')::INT)
    WITH CHECK (requester_user_id = nullif(current_setting('app.current_user_id', true), '')::INT
             OR mentor_user_id    = nullif(current_setting('app.current_user_id', true), '')::INT);

-- @@ 7.2 report_viewer: icazə verilən və qadağan olunan əməliyyatlar
SET ROLE report_viewer;
SELECT project_name, fill_pct FROM vw_project_dashboard ORDER BY project_id LIMIT 3;
SELECT * FROM users LIMIT 1;
SELECT * FROM audit_log LIMIT 1;
DELETE FROM project WHERE project_id = 1;
RESET ROLE;
-- @@ 7.3 app_user: icazə verilən və qadağan olunan əməliyyatlar
SET ROLE app_user;
SELECT user_id, full_name, email FROM users WHERE user_id = 2;
SELECT password_hash FROM users WHERE user_id = 2;
DELETE FROM project WHERE project_id = 1;
SELECT * FROM audit_log LIMIT 1;
UPDATE users SET system_role = 'admin' WHERE user_id = 2;
BEGIN;
INSERT INTO project (owner_user_id, category_id, project_name, description) VALUES (2, 1, 'Test layihə', 'app_user icazəli INSERT');
SELECT project_id, project_name, status FROM project WHERE project_name = 'Test layihə';
ROLLBACK;
-- @@ 7.4 Row-Level Security: eyni sorğu müxtəlif istifadəçi kontekstində
SELECT 'RLS konteksti yoxdur' AS kontekst, count(*) AS görünən_sorğular FROM support_request;
SET app.current_user_id = '2';
SELECT 'user_id = 2' AS kontekst, count(*) AS görünən_sorğular FROM support_request;
SELECT request_id, requester_user_id, mentor_user_id, support_type FROM support_request ORDER BY request_id;
RESET ROLE;
SELECT 'superuser (RLS tətbiq olunmur)' AS kontekst, count(*) AS görünən_sorğular FROM support_request;
