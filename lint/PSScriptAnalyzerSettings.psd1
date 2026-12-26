# [EN] The PowerShell profile (docs/Lint.md): the analyzer's errors and warnings, without two style rules.
# [CN] PowerShell 规则集（docs/Lint.md）：分析器的错误与警告，去掉两条风格规则。
@{
    Severity     = @('Error', 'Warning')
    ExcludeRules = @('PSAvoidUsingWriteHost', 'PSUseSingularNouns')
}
