-- Datos de prueba para Goji (PostgreSQL 17).
-- Todos los registros principales quedan marcados con el prefijo 'seed_'.
-- TaskItems.Status usa los valores de dominio: To Do, In Progress, In Review, Done.
-- Alarms.Status usa el CHECK de la tabla: Pending, Processing, Fired, Cancelled.

BEGIN;

CREATE TEMP TABLE seed_users ON COMMIT DROP AS
SELECT g AS idx,
       gen_random_uuid() AS id,
       'seed_user_' || g AS name
FROM generate_series(1, 200) AS gs(g);

CREATE TEMP TABLE seed_projects ON COMMIT DROP AS
SELECT g AS idx,
       gen_random_uuid() AS id,
       'seed_project_' || g AS name
FROM generate_series(1, 50) AS gs(g);

INSERT INTO Users (Id, Name, Email, Active, CreatedAt)
SELECT id,
       name,
       name || '@seed.example.test',
       true,
       now() - ((idx % 365) || ' days')::interval
FROM seed_users;

INSERT INTO Projects (Id, BusinessKey, Name, CreatedAt)
SELECT id,
       'seed_bk_' || idx,
       name,
       now() - ((idx % 365) || ' days')::interval
FROM seed_projects;

-- Cada usuario pertenece a 5 proyectos distintos.
INSERT INTO ProjectUsers (ProjectId, UserId)
SELECT p.id, u.id
FROM seed_users u
CROSS JOIN generate_series(0, 4) AS k(k)
JOIN seed_projects p ON p.idx = 1 + ((u.idx - 1 + k * 7) % 50)
ON CONFLICT DO NOTHING;

-- 50000 tareas repartidas entre los 50 proyectos.
-- El AssigneeId se sesga con power(..., 3): pocos usuarios concentran
-- muchisimas tareas y la mayoria queda con pocas.
-- Aproximadamente el 30 por ciento de las tareas queda en estado Done.
INSERT INTO TaskItems (Id, Name, ProjectId, AssigneeId, Description, Status, Priority, CreatedAt)
SELECT gen_random_uuid(),
       'seed_task_' || g,
       p.id,
       u.id,
       'seed_description_' || g,
       CASE
           WHEN g % 10 < 3 THEN 'Done'
           WHEN g % 10 < 5 THEN 'In Progress'
           WHEN g % 10 < 7 THEN 'In Review'
           ELSE 'To Do'
       END,
       (ARRAY['Lowest', 'Low', 'Medium', 'High', 'Highest'])[1 + (g % 5)],
       now() - ((g % 365) || ' days')::interval
FROM generate_series(1, 50000) AS gs(g)
JOIN seed_projects p ON p.idx = 1 + ((g * 31) % 50)
JOIN seed_users u
  ON u.idx = 1 + floor(
         200 * power((((g * 7919) % 50000)::numeric / 50000.0), 3)
     )::int;

-- Asegura que todo asignado a una tarea tambien figure como miembro del proyecto.
INSERT INTO ProjectUsers (ProjectId, UserId)
SELECT DISTINCT t.ProjectId, t.AssigneeId
FROM TaskItems t
WHERE t.Name LIKE 'seed!_%' ESCAPE '!'
ON CONFLICT DO NOTHING;

-- 5000 alarmas ligadas a tareas y usuarios existentes.
-- Las Pending/Processing quedan con TriggerAtUtc futuro (hasta 365 dias),
-- las Fired quedan ya disparadas y las Cancelled no se disparan.
WITH src AS (
    SELECT g AS idx,
           t.id AS task_id,
           t.assignee_id AS user_id,
           (ARRAY['Pending', 'Processing', 'Fired', 'Cancelled'])[1 + (g % 4)] AS status
    FROM generate_series(1, 5000) AS gs(g)
    JOIN (
        SELECT Id AS id,
               AssigneeId AS assignee_id,
               row_number() OVER (ORDER BY Id) AS rn
        FROM TaskItems
        WHERE Name LIKE 'seed!_%' ESCAPE '!'
    ) t ON t.rn = 1 + ((g * 37 - 1) % 50000)
)
INSERT INTO Alarms (Id, TaskItemId, UserId, TriggerAtUtc, Status, FiredAtUtc, LockedUntilUtc, CreatedAt)
SELECT gen_random_uuid(),
       task_id,
       user_id,
       CASE
           WHEN status = 'Fired'
               THEN now() - ((1 + (idx % 60)) || ' days')::interval
           ELSE now() + ((1 + ((idx * 53) % 365)) || ' days')::interval
       END,
       status,
       CASE
           WHEN status = 'Fired'
               THEN now() - ((idx % 60) || ' days')::interval
           ELSE NULL
       END,
       CASE
           WHEN status = 'Processing'
               THEN now() + interval '365 days'
           ELSE NULL
       END,
       now() - ((idx % 90) || ' days')::interval
FROM src;

COMMIT;

SELECT 'Alarms' AS table_name, count(*) AS row_count FROM Alarms
UNION ALL
SELECT 'ProjectUsers', count(*) FROM ProjectUsers
UNION ALL
SELECT 'Projects', count(*) FROM Projects
UNION ALL
SELECT 'TaskItems', count(*) FROM TaskItems
UNION ALL
SELECT 'Users', count(*) FROM Users
ORDER BY table_name;
