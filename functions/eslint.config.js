const js = require("@eslint/js");
const globals = require("globals");
const google = require("eslint-config-google");

// eslint-config-google still uses rules that ESLint 9 removed.
const googleRules = {...google.rules};
delete googleRules["valid-jsdoc"];
delete googleRules["require-jsdoc"];

module.exports = [
  js.configs.recommended,
  {
    languageOptions: {
      ecmaVersion: 2018,
      sourceType: "commonjs",
      globals: {...globals.node},
    },
    rules: {
      ...googleRules,
      "no-restricted-globals": ["error", "name", "length"],
      "prefer-arrow-callback": "error",
      "quotes": ["error", "double", {"allowTemplateLiterals": true}],
    },
  },
  {
    files: ["**/*.spec.*"],
    languageOptions: {globals: {...globals.mocha}},
  },
];
