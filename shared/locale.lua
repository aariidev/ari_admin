AriAdmin = AriAdmin or {}
AriAdmin.LocaleData = AriAdmin.LocaleData or {}

function AriAdmin.L(key, ...)
    local lang = (Config and Config.Locale) or 'es'
    local pack = AriAdmin.LocaleData[lang] or AriAdmin.LocaleData.es or {}
    local str = pack[key] or AriAdmin.LocaleData.es[key] or key
    if select('#', ...) > 0 then
        return string.format(str, ...)
    end
    return str
end