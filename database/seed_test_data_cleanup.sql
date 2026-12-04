-- Limpieza de los datos sembrados por seed_test_data.sql.
-- Borra solo lo marcado con el prefijo 'seed_' respetando el orden de FK.

BEGIN;

DELETE FROM Alarms
WHERE TaskItemId IN (
        SELECT Id FROM TaskItems WHERE Name LIKE 'seed!_%' ESCAPE '!'
    )
   OR UserId IN (
        SELECT Id FROM Users WHERE Name LIKE 'seed!_%' ESCAPE '!'
    );

DELETE FROM TaskItems
WHERE Name LIKE 'seed!_%' ESCAPE '!';

DELETE FROM ProjectUsers
WHERE ProjectId IN (
        SELECT Id FROM Projects WHERE Name LIKE 'seed!_%' ESCAPE '!'
    )
   OR UserId IN (
        SELECT Id FROM Users WHERE Name LIKE 'seed!_%' ESCAPE '!'
    );

DELETE FROM Projects
WHERE Name LIKE 'seed!_%' ESCAPE '!';

DELETE FROM Users
WHERE Name LIKE 'seed!_%' ESCAPE '!';

COMMIT;
