-- Establece el minimo de seguidores incluso si el ajuste todavia no existe.
INSERT INTO "AppSetting" ("key", "value", "updatedAt")
VALUES ('lives.minFollowers', '50'::jsonb, CURRENT_TIMESTAMP)
ON CONFLICT ("key") DO UPDATE
SET "value" = EXCLUDED."value", "updatedAt" = EXCLUDED."updatedAt";
