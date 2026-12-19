const env = require("./env");
const base = {
  username: env.DB_USER,
  password: env.DB_PASSWORD,
  host: env.DB_HOST,
  port: env.DB_PORT,
  dialect: "postgres",
  logging: false,
  dialectOptions: {options: `-c search_path=${env.DB_SCHEMA}`, ...(env.DB_SSL === 'true' ? {ssl:{require:true,rejectUnauthorized:true}} : {})},
  define: {schema: env.DB_SCHEMA},
  migrationStorageTableSchema: env.DB_SCHEMA,
  seederStorageTableSchema: env.DB_SCHEMA,
  pool: { max: 10, min: 0, idle: 10000 },
  seederStorage: "sequelize",
};
module.exports = {
  development: { ...base, database: env.DB_NAME },
  production: { ...base, database: env.DB_NAME },
  test: { ...base, database: env.DB_TEST_NAME },
};
