// [EN] Unit tests of cyl-source.mjs, the comment stripper shared by the source guards. [CN] cyl-source.mjs（各源码守卫共用的注释剥离器）的单元测试。
import test from 'node:test';
import assert from 'node:assert/strict';
import { stripComments } from './cyl-source.mjs';

test('a regex literal that holds slashes is kept, and the code after it', () => {
  const source = "if (/^https?:\\/\\//.test(path)) { return 1; } // gone\nconst a = x / 2; /* gone */ const b = [/[/]*/g, '//kept'];";
  assert.equal(stripComments(source), "if (/^https?:\\/\\//.test(path)) { return 1; } \nconst a = x / 2;  const b = [/[/]*/g, '//kept'];");
});

test('a block comment keeps its line breaks, so line numbers do not move', () => {
  assert.equal(stripComments('a;/* x\ny\nz */b;'), 'a;\n\nb;');
});

test('a comment marker inside a string or a template literal is not a comment', () => {
  assert.equal(stripComments("const u = 'http://x'; const t = `a // b`; // gone"), "const u = 'http://x'; const t = `a // b`; ");
});

test('commented-out code disappears, so it satisfies no guard', () => {
  assert.equal(stripComments('// return foo();\nreturn bar();').trim(), 'return bar();');
});
