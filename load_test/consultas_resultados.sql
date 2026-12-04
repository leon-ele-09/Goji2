\echo 1. usuarios con mas tickets y cuantos cerrados
SELECT u.Id, u.Name,
       count(t.Id) AS total_tickets,
       count(t.Id) FILTER (WHERE t.Status = 'Done') AS closed_tickets
FROM Users u
LEFT JOIN TaskItems t ON t.AssigneeId = u.Id
GROUP BY u.Id, u.Name
ORDER BY total_tickets DESC, closed_tickets DESC
LIMIT 10;

\echo 2. las tareas de un proyecto
SELECT * FROM TaskItems
WHERE ProjectId = (SELECT ProjectId FROM TaskItems ORDER BY Id LIMIT 1)
LIMIT 10;

\echo 3. las alarmas de una tarea
SELECT * FROM Alarms
WHERE TaskItemId = (SELECT TaskItemId FROM Alarms ORDER BY Id LIMIT 1)
ORDER BY TriggerAtUtc
LIMIT 10;

\echo 4. usuarios con mas proyectos
SELECT u.Id, u.Name, count(pu.ProjectId) AS total_proyectos
FROM Users u
LEFT JOIN ProjectUsers pu ON pu.UserId = u.Id
GROUP BY u.Id, u.Name
ORDER BY total_proyectos DESC, u.Name
LIMIT 10;

\echo 5. usuarios con mas alarmas y cuantas ya dispararon
SELECT u.Id, u.Name,
       count(a.Id) AS total_alarmas,
       count(a.Id) FILTER (WHERE a.Status = 'Fired') AS disparadas
FROM Users u
LEFT JOIN Alarms a ON a.UserId = u.Id
GROUP BY u.Id, u.Name
ORDER BY total_alarmas DESC, disparadas DESC
LIMIT 10;
