-- Campus Online — Milestone 3: fiziki verilənlər bazası (PostgreSQL 14+)
-- 1) Əvvəlcə bazanı yaradın:   CREATE DATABASE campus_online ENCODING 'UTF8';
-- 2) campus_online bazasına qoşulun (psql: \c campus_online).
-- 3) Bu faylı, sonra insert.sql faylını işə salın (boş baza üzərində).

BEGIN;

CREATE SCHEMA campus;
SET search_path TO campus;

-- 1. Müstəqil cədvəllər
CREATE TABLE users (
    user_id        INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name      VARCHAR(100) NOT NULL CHECK (btrim(full_name) <> ''),
    username       VARCHAR(30)  NOT NULL UNIQUE CHECK (char_length(username) >= 3),
    email          VARCHAR(100) NOT NULL UNIQUE
                   CHECK (email = lower(email) AND email LIKE '%_@_%._%'),
    password_hash  VARCHAR(255) NOT NULL,
    bio            TEXT,
    joined_at      TIMESTAMPTZ  NOT NULL DEFAULT now(),
    account_status VARCHAR(12)  NOT NULL DEFAULT 'active'
                   CHECK (account_status IN ('active','suspended','deactivated')),
    system_role    VARCHAR(10)  NOT NULL DEFAULT 'member'
                   CHECK (system_role IN ('member','admin'))
);

CREATE TABLE skill (
    skill_id          INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    skill_name        VARCHAR(60) NOT NULL UNIQUE,
    skill_description TEXT
);

CREATE TABLE interest (
    interest_id   INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    interest_name VARCHAR(60) NOT NULL UNIQUE
);

CREATE TABLE category (
    category_id   INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    category_name VARCHAR(60) NOT NULL UNIQUE
);

-- 2. İstifadəçiyə bağlı cədvəllər
CREATE TABLE mentor_profile (
    user_id      INTEGER PRIMARY KEY REFERENCES users ON DELETE RESTRICT,
    headline     VARCHAR(150) NOT NULL,
    is_available BOOLEAN      NOT NULL DEFAULT TRUE,
    activated_at TIMESTAMPTZ  NOT NULL DEFAULT now()
);

CREATE TABLE user_skill (
    user_id           INTEGER      NOT NULL REFERENCES users ON DELETE RESTRICT,
    skill_id          INTEGER      NOT NULL REFERENCES skill ON DELETE RESTRICT,
    proficiency_level VARCHAR(12)  NOT NULL DEFAULT 'beginner'
                      CHECK (proficiency_level IN ('beginner','intermediate','advanced','expert')),
    years_experience  NUMERIC(4,1) NOT NULL DEFAULT 0 CHECK (years_experience BETWEEN 0 AND 60),
    can_mentor        BOOLEAN      NOT NULL DEFAULT FALSE,
    PRIMARY KEY (user_id, skill_id)
);

CREATE TABLE user_interest (
    user_id     INTEGER NOT NULL REFERENCES users    ON DELETE RESTRICT,
    interest_id INTEGER NOT NULL REFERENCES interest ON DELETE RESTRICT,
    PRIMARY KEY (user_id, interest_id)
);

-- 3. Layihələr
CREATE TABLE project (
    project_id    INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    owner_user_id INTEGER      NOT NULL REFERENCES users    ON DELETE RESTRICT,
    category_id   INTEGER      NOT NULL REFERENCES category ON DELETE RESTRICT,
    project_name  VARCHAR(120) NOT NULL,
    description   TEXT         NOT NULL,
    status        VARCHAR(12)  NOT NULL DEFAULT 'idea'
                  CHECK (status IN ('idea','recruiting','active','paused','completed')),
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at    TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CHECK (updated_at >= created_at)
);

CREATE TABLE project_skill (
    project_id INTEGER NOT NULL REFERENCES project ON DELETE RESTRICT,
    skill_id   INTEGER NOT NULL REFERENCES skill   ON DELETE RESTRICT,
    PRIMARY KEY (project_id, skill_id)
);

CREATE TABLE project_role (
    role_id     INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    project_id  INTEGER     NOT NULL REFERENCES project ON DELETE RESTRICT,
    role_name   VARCHAR(60) NOT NULL,
    description TEXT,
    slots_total SMALLINT    NOT NULL DEFAULT 1 CHECK (slots_total > 0),
    UNIQUE (project_id, role_name)
);

CREATE TABLE project_member (
    project_member_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    role_id           INTEGER     NOT NULL REFERENCES project_role ON DELETE RESTRICT,
    user_id           INTEGER     NOT NULL REFERENCES users        ON DELETE RESTRICT,
    joined_at         TIMESTAMPTZ NOT NULL DEFAULT now(),
    membership_status VARCHAR(10) NOT NULL DEFAULT 'active'
                      CHECK (membership_status IN ('active','left','removed')),
    UNIQUE (role_id, user_id)
);

-- 4. Müraciət, dəstək və bildirişlər
CREATE TABLE join_application (
    application_id    INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    role_id           INTEGER     NOT NULL REFERENCES project_role ON DELETE RESTRICT,
    applicant_user_id INTEGER     NOT NULL REFERENCES users ON DELETE RESTRICT,
    reviewed_by       INTEGER     REFERENCES users ON DELETE RESTRICT,
    message           TEXT,
    status            VARCHAR(10) NOT NULL DEFAULT 'pending'
                      CHECK (status IN ('pending','accepted','rejected')),
    submitted_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    reviewed_at       TIMESTAMPTZ,
    CONSTRAINT chk_application_review CHECK (
        (status = 'pending'  AND reviewed_by IS NULL     AND reviewed_at IS NULL) OR
        (status <> 'pending' AND reviewed_by IS NOT NULL AND reviewed_at IS NOT NULL)),
    CHECK (reviewed_at >= submitted_at)
);

-- Eyni istifadəçinin eyni rola yalnız bir gözləyən müraciəti ola bilər
CREATE UNIQUE INDEX uq_pending_application
    ON join_application (role_id, applicant_user_id) WHERE status = 'pending';

CREATE TABLE support_request (
    request_id        INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    requester_user_id INTEGER     NOT NULL REFERENCES users ON DELETE RESTRICT,
    mentor_user_id    INTEGER     REFERENCES mentor_profile ON DELETE RESTRICT,
    project_id        INTEGER     REFERENCES project        ON DELETE RESTRICT,
    support_type      VARCHAR(20) NOT NULL
                      CHECK (support_type IN ('mentorship','technical','feedback','consultation')),
    description       TEXT        NOT NULL,
    status            VARCHAR(10) NOT NULL DEFAULT 'pending'
                      CHECK (status IN ('pending','accepted','completed','rejected')),
    created_at        TIMESTAMPTZ NOT NULL DEFAULT now(),
    resolved_at       TIMESTAMPTZ,
    CONSTRAINT chk_mentorship_mentor CHECK (support_type <> 'mentorship' OR mentor_user_id IS NOT NULL),
    CONSTRAINT chk_not_self_mentor   CHECK (mentor_user_id <> requester_user_id),
    CONSTRAINT chk_resolved_at       CHECK ((status IN ('completed','rejected')) = (resolved_at IS NOT NULL)),
    CHECK (resolved_at >= created_at)
);

CREATE TABLE content_report (
    report_id        INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    reporter_user_id INTEGER     NOT NULL REFERENCES users ON DELETE RESTRICT,
    reported_user_id INTEGER     REFERENCES users   ON DELETE RESTRICT,
    project_id       INTEGER     REFERENCES project ON DELETE RESTRICT,
    reviewed_by      INTEGER     REFERENCES users   ON DELETE RESTRICT,
    reason           TEXT        NOT NULL,
    status           VARCHAR(10) NOT NULL DEFAULT 'pending'
                     CHECK (status IN ('pending','resolved','dismissed')),
    created_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
    reviewed_at      TIMESTAMPTZ,
    CONSTRAINT chk_report_target CHECK (num_nonnulls(reported_user_id, project_id) = 1),
    CONSTRAINT chk_not_self_report CHECK (reported_user_id <> reporter_user_id),
    CONSTRAINT chk_report_review CHECK (
        (status = 'pending'  AND reviewed_by IS NULL     AND reviewed_at IS NULL) OR
        (status <> 'pending' AND reviewed_by IS NOT NULL AND reviewed_at IS NOT NULL)),
    CHECK (reviewed_at >= created_at)
);

-- 5. Trigger-lər (cədvəllərarası biznes qaydaları)
CREATE FUNCTION fn_check_role_slots() RETURNS trigger
LANGUAGE plpgsql SET search_path = campus AS $$
DECLARE v_total SMALLINT; v_used INTEGER;
BEGIN
    IF NEW.membership_status = 'active' THEN
        -- rol sətri kilidlənir ki, paralel əlavələr limiti aşmasın
        SELECT slots_total INTO v_total FROM project_role WHERE role_id = NEW.role_id FOR UPDATE;
        SELECT count(*) INTO v_used FROM project_member
         WHERE role_id = NEW.role_id AND membership_status = 'active'
           AND project_member_id IS DISTINCT FROM NEW.project_member_id;
        IF v_used >= v_total THEN
            RAISE EXCEPTION 'Rol % üçün boş yer yoxdur (limit: %)', NEW.role_id, v_total;
        END IF;
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER trg_role_slots BEFORE INSERT OR UPDATE ON project_member
    FOR EACH ROW EXECUTE FUNCTION fn_check_role_slots();

CREATE FUNCTION fn_check_slots_reduce() RETURNS trigger
LANGUAGE plpgsql SET search_path = campus AS $$
BEGIN
    IF NEW.slots_total < (SELECT count(*) FROM project_member
                          WHERE role_id = NEW.role_id AND membership_status = 'active') THEN
        RAISE EXCEPTION 'slots_total aktiv üzvlərin sayından az ola bilməz';
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER trg_slots_reduce BEFORE UPDATE OF slots_total ON project_role
    FOR EACH ROW EXECUTE FUNCTION fn_check_slots_reduce();

CREATE FUNCTION fn_check_application_reviewer() RETURNS trigger
LANGUAGE plpgsql SET search_path = campus AS $$
BEGIN
    IF NEW.reviewed_by IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM project_role r JOIN project p USING (project_id)
                       WHERE r.role_id = NEW.role_id AND p.owner_user_id = NEW.reviewed_by)
       AND NOT EXISTS (SELECT 1 FROM users
                       WHERE user_id = NEW.reviewed_by AND system_role = 'admin') THEN
        RAISE EXCEPTION 'Müraciət haqqında qərarı yalnız layihə sahibi və ya admin verə bilər';
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER trg_application_reviewer BEFORE INSERT OR UPDATE ON join_application
    FOR EACH ROW EXECUTE FUNCTION fn_check_application_reviewer();

CREATE FUNCTION fn_check_report_reviewer() RETURNS trigger
LANGUAGE plpgsql SET search_path = campus AS $$
BEGIN
    IF NEW.reviewed_by IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM users
                       WHERE user_id = NEW.reviewed_by AND system_role = 'admin') THEN
        RAISE EXCEPTION 'Bildirişi yalnız admin araşdıra bilər';
    END IF;
    RETURN NEW;
END $$;
CREATE TRIGGER trg_report_reviewer BEFORE INSERT OR UPDATE ON content_report
    FOR EACH ROW EXECUTE FUNCTION fn_check_report_reviewer();

CREATE FUNCTION fn_touch_project() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    NEW.updated_at := now();
    RETURN NEW;
END $$;
CREATE TRIGGER trg_touch_project BEFORE UPDATE ON project
    FOR EACH ROW EXECUTE FUNCTION fn_touch_project();

-- 6. View-lar
CREATE VIEW v_role_availability AS
SELECT r.role_id, p.project_name, r.role_name, r.slots_total,
       count(m.project_member_id) AS active_members,
       r.slots_total - count(m.project_member_id) AS open_slots
FROM project_role r
JOIN project p USING (project_id)
LEFT JOIN project_member m ON m.role_id = r.role_id AND m.membership_status = 'active'
GROUP BY r.role_id, p.project_name;

CREATE VIEW v_project_overview AS
SELECT p.project_id, p.project_name, c.category_name, u.full_name AS owner_name, p.status
FROM project p
JOIN category c USING (category_id)
JOIN users u ON u.user_id = p.owner_user_id;

-- 7. İndekslər (xarici açarlar və tez filtrlənən sütunlar)
CREATE INDEX idx_user_skill_skill_id ON user_skill (skill_id);
CREATE INDEX idx_user_interest_interest_id ON user_interest (interest_id);
CREATE INDEX idx_project_owner_user_id ON project (owner_user_id);
CREATE INDEX idx_project_category_id ON project (category_id);
CREATE INDEX idx_project_status ON project (status);
CREATE INDEX idx_project_skill_skill_id ON project_skill (skill_id);
CREATE INDEX idx_project_member_user_id ON project_member (user_id);
CREATE INDEX idx_join_application_applicant_user_id ON join_application (applicant_user_id);
CREATE INDEX idx_support_request_requester_user_id ON support_request (requester_user_id);
CREATE INDEX idx_support_request_mentor_user_id ON support_request (mentor_user_id);
CREATE INDEX idx_support_request_project_id ON support_request (project_id);
CREATE INDEX idx_content_report_status ON content_report (status);

CREATE VIEW v_platform_stats AS
SELECT (SELECT count(*) FROM users)    AS total_users,
       (SELECT count(*) FROM project)  AS total_projects,
       (SELECT count(*) FROM project_member   WHERE membership_status = 'active') AS active_memberships,
       (SELECT count(*) FROM join_application WHERE status = 'accepted')          AS accepted_applications,
       (SELECT count(*) FROM support_request  WHERE status = 'completed')         AS completed_support;

COMMIT;
