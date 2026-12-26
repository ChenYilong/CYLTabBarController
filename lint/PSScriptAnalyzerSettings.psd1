# [EN] The PowerShell profile (docs/Lint.md): parse errors, errors and warnings, without two style rules.
# [CN] PowerShell 规则集（docs/Lint.md）：解析错误、错误与警告，去掉两条风格规则。
@{
    Severity     = @('ParseError', 'Error', 'Warning')
    ExcludeRules = @('PSAvoidUsingWriteHost', 'PSUseSingularNouns')
}
