SELECT COUNT(*) AS products FROM "Products";
SELECT COUNT(*) AS merchants FROM "Users" WHERE "Role"=1;
SELECT COUNT(*) AS admins FROM "Users" WHERE "Role"=0;
