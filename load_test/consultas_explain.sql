\echo 1. tickets por usuario y cuantos cerrados
EXPLAIN (ANALYZE, BUFFERS)
SELECT u.Id, u.Name,
       count(t.Id) AS total_tickets,
       count(t.Id) FILTER (WHERE t.Status = 'Done') AS closed_tickets
FROM Users u
LEFT JOIN TaskItems t ON t.AssigneeId = u.Id
GROUP BY u.Id, u.Name
ORDER BY total_tickets DESC, closed_tickets DESC;

\echo 2. las tareas de un proyecto
EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM TaskItems
WHERE ProjectId = (SELECT ProjectId FROM TaskItems LIMIT 1);

\echo 3. las alarmas de una tarea
EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM Alarms
WHERE TaskItemId = (SELECT TaskItemId FROM Alarms LIMIT 1)
ORDER BY TriggerAtUtc;

\echo 4. proyectos por usuario
EXPLAIN (ANALYZE, BUFFERS)
SELECT u.Id, u.Name, count(pu.ProjectId) AS total_proyectos
FROM Users u
LEFT JOIN ProjectUsers pu ON pu.UserId = u.Id
GROUP BY u.Id, u.Name
ORDER BY total_proyectos DESC;

\echo 5. alarmas por usuario y cuantas ya dispararon
EXPLAIN (ANALYZE, BUFFERS)
SELECT u.Id, u.Name,
       count(a.Id) AS total_alarmas,
       count(a.Id) FILTER (WHERE a.Status = 'Fired') AS disparadas
FROM Users u
LEFT JOIN Alarms a ON a.UserId = u.Id
GROUP BY u.Id, u.Name
ORDER BY total_alarmas DESC, disparadas DESC;
