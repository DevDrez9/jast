-- Solo para E2E: baja el minimo de seguidores a 1.
UPDATE "AppSetting" SET "value" = '1'::jsonb, "updatedAt" = CURRENT_TIMESTAMP WHERE "key" = 'lives.minFollowers';
