// [EN] The TypeScript / JavaScript profile (React Native, Mini Program, HarmonyOS .ts, scripts). Few rules, each one a likely
//      bug (docs/Lint.md). Runs from a copy next to the pinned node_modules (lint/linters/ts.py).
// [CN] TypeScript / JavaScript 规则集（React Native、小程序、HarmonyOS .ts、脚本）：只收可能是 bug 的少量规则（docs/Lint.md）。
import globals from 'globals';
import hooks from 'eslint-plugin-react-hooks';
import tseslint from 'typescript-eslint';

const miniProgram = Object.fromEntries(['wx', 'App', 'Page', 'Component', 'Behavior', 'getApp', 'getCurrentPages',
  'requirePlugin', 'WXWebAssembly'].map((name) => [name, 'readonly']));

const bugs = ['array-callback-return', 'no-async-promise-executor', 'no-cond-assign', 'no-constant-binary-expression',
  'no-constant-condition', 'no-dupe-args', 'no-dupe-else-if', 'no-dupe-keys', 'no-duplicate-case', 'no-fallthrough',
  'no-loss-of-precision', 'no-prototype-builtins', 'no-self-assign', 'no-self-compare', 'no-template-curly-in-string',
  'no-unreachable', 'no-unsafe-finally', 'no-unsafe-negation', 'no-unsafe-optional-chaining',
  'no-unused-private-class-members', 'no-useless-catch', 'use-isnan', 'valid-typeof'];

const unused = ['error', { args: 'none', caughtErrors: 'none' }];

export default [
  { linterOptions: { reportUnusedDisableDirectives: 'off' } },
  {
    files: ['**/*.{js,mjs,ts,tsx}'],
    languageOptions: {
      sourceType: 'module',
      parserOptions: { ecmaFeatures: { jsx: true } },
      globals: { ...globals.node, ...globals.browser, ...miniProgram },
    },
    plugins: { 'react-hooks': hooks },
    rules: {
      ...Object.fromEntries(bugs.map((name) => [name, 'error'])),
      eqeqeq: ['error', 'smart'],
      'react-hooks/rules-of-hooks': 'error',
      'react-hooks/exhaustive-deps': 'error',
    },
  },
  { files: ['**/*.{js,mjs}'], rules: { 'no-undef': 'error', 'no-unused-vars': unused } },
  {
    files: ['**/*.{ts,tsx}'],
    languageOptions: { parser: tseslint.parser },
    plugins: { '@typescript-eslint': tseslint.plugin },
    rules: { '@typescript-eslint/no-non-null-assertion': 'error', '@typescript-eslint/no-unused-vars': unused },
  },
];
