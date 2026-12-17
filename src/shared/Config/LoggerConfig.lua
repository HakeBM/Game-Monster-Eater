local RunService = game:GetService("RunService")

local IS_STUDIO = RunService:IsStudio()

return {
	MinLevel = if IS_STUDIO then "Debug" else "Warn",
	CategoryLevels = {},
	DisabledCategories = {},
	BufferSize = 500,
	ThrottleSeconds = 1,
	CaptureScriptErrors = true,
	SummaryInterval = if IS_STUDIO then 60 else 0,
	PrintReportOnClose = IS_STUDIO,
	rata
}