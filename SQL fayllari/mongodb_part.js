// Campus Online — Milestone 4: MongoDB komponenti (fəaliyyət logları)
// İşə salmaq üçün:  mongosh campus_online_nosql mongodb_part.js   (və ya mongosh daxilində load("mongodb_part.js"))
// user_id, project_id, role_id sahələri PostgreSQL-dəki eyni identifikatorlara istinad edir.

use("campus_online_nosql");
db.activity_logs.drop();

// 1. Kolleksiya və 10 sənəd (hər hadisə növünün details strukturu fərqlidir)
db.activity_logs.insertMany([
  { event_type: "login", user_id: 2, username: "tural_a", timestamp: ISODate("2026-12-01T08:15:00Z"),
    details: { ip: "10.0.0.12", device: { os: "Windows 11", browser: "Chrome" } }, tags: ["auth"] },
  { event_type: "project_created", user_id: 11, username: "fidan_n", timestamp: ISODate("2026-12-01T09:30:00Z"),
    details: { project_id: 12, project_name: "Onlayn Viktorina", category: "Təhsil" }, tags: ["project"] },
  { event_type: "application_submitted", user_id: 8, username: "orxan_s", timestamp: ISODate("2026-12-02T11:05:00Z"),
    details: { project_id: 5, role_id: 7, message_length: 112 }, tags: ["application", "project"] },
  { event_type: "application_reviewed", user_id: 9, username: "sabina_r", timestamp: ISODate("2026-12-02T14:20:00Z"),
    details: { application_id: 12, decision: "rejected", project_id: 2 }, tags: ["application"] },
  { event_type: "login", user_id: 5, username: "leyla_a", timestamp: ISODate("2026-12-03T07:50:00Z"),
    details: { ip: "10.0.0.37", device: { os: "Android 14", browser: "Firefox" } }, tags: ["auth", "mobile"] },
  { event_type: "support_requested", user_id: 6, username: "elvin_m", timestamp: ISODate("2026-12-03T10:40:00Z"),
    details: { support_type: "mentorship", mentor_user_id: 4, project_id: 4, topic: "Sensor kodunun yazılması" }, tags: ["support"] },
  { event_type: "skill_added", user_id: 12, username: "murad_v", timestamp: ISODate("2026-12-04T12:00:00Z"),
    details: { skill: "SQL", proficiency_level: "beginner" }, tags: ["profile"] },
  { event_type: "report_filed", user_id: 10, username: "kamran_h", timestamp: ISODate("2026-12-05T16:10:00Z"),
    details: { target_type: "project", target_id: 7, reason_code: "spam" }, tags: ["moderation"] },
  { event_type: "application_submitted", user_id: 5, username: "leyla_a", timestamp: ISODate("2026-12-06T09:25:00Z"),
    details: { project_id: 6, role_id: 8, message_length: 64 }, tags: ["application", "project", "mobile"] },
  { event_type: "profile_updated", user_id: 3, username: "nigar_h", timestamp: ISODate("2026-12-07T13:45:00Z"),
    details: { changed_fields: ["bio", "full_name"] }, tags: ["profile"] }
]);
print("Daxil edilən sənəd sayı: " + db.activity_logs.countDocuments());

// 2. Filtrasiya və sıralama: müraciətlərlə bağlı hadisələr, ən yenisi birinci
print("--- find: application_* hadisələri (yeni → köhnə) ---");
db.activity_logs.find(
  { event_type: { $in: ["application_submitted", "application_reviewed"] }, timestamp: { $gte: ISODate("2026-12-01T00:00:00Z") } },
  { _id: 0, event_type: 1, username: 1, timestamp: 1, "details.project_id": 1 }
).sort({ timestamp: -1 }).forEach(d => printjson(d));

// 3. Aqreqasiya: hadisə növü üzrə say və unikal istifadəçi sayı
print("--- aggregate: hadisə növü üzrə statistika ---");
db.activity_logs.aggregate([
  { $group: { _id: "$event_type", total: { $sum: 1 }, users: { $addToSet: "$user_id" } } },
  { $project: { _id: 0, event_type: "$_id", total: 1, unique_users: { $size: "$users" } } },
  { $sort: { total: -1, event_type: 1 } }
]).forEach(d => printjson(d));

// 4. İndeks: istifadəçi üzrə axtarış və vaxta görə sıralama üçün
db.activity_logs.createIndex({ user_id: 1, timestamp: -1 });
