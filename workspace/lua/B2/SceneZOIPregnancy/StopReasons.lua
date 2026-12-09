-- SPDX-License-Identifier: GPL-3.0-only
local M = {}
-- Translators may move either placeholder. SceneZOI supplies the heading.
local translations = {
    ["en-us"] = {
        refused = "{leaver} ended the encounter after {partner} asked to keep the condom on.",
        removed = "{leaver} ended the encounter after {partner} removed the condom.",
        refused_generic = "The partners could not agree about keeping the condom on.",
        removed_generic = "One partner ended the encounter after the condom came off.",
    },
    ["ko-kr"] = {
        refused = "콘돔을 그대로 두자는 {partner}의 말에 {leaver} 쪽에서 만남을 끝냈습니다.",
        removed = "{partner} 쪽에서 콘돔을 빼자 {leaver} 쪽에서 만남을 끝냈습니다.",
        refused_generic = "콘돔을 그대로 둘지를 두고 두 사람의 의견이 엇갈렸습니다.",
        removed_generic = "콘돔을 빼자 한 사람이 만남을 끝냈습니다.",
    },
    ["de-de"] = {
        refused = "{leaver} beendete das Treffen, nachdem {partner} darum gebeten hatte, das Kondom anzulassen.",
        removed = "{leaver} beendete das Treffen, nachdem {partner} das Kondom abgenommen hatte.",
        refused_generic = "Beide konnten sich nicht darauf einigen, das Kondom anzulassen.",
        removed_generic = "Eine Person beendete das Treffen, nachdem das Kondom abgenommen worden war.",
    },
    ["es-es"] = {
        refused = "{leaver} dio por terminado el encuentro cuando {partner} pidió dejar puesto el preservativo.",
        removed = "{leaver} dio por terminado el encuentro después de que {partner} quitara el preservativo.",
        refused_generic = "No hubo acuerdo sobre dejar puesto el preservativo.",
        removed_generic = "El encuentro terminó después de que se quitara el preservativo.",
    },
    ["fr-fr"] = {
        refused = "{leaver} a mis fin au rapport après que {partner} a demandé de garder le préservatif.",
        removed = "{leaver} a mis fin au rapport après que {partner} a retiré le préservatif.",
        refused_generic = "Impossible de se mettre d’accord sur le fait de garder le préservatif.",
        removed_generic = "Le rapport s’est arrêté après le retrait du préservatif.",
    },
    ["it-it"] = {
        refused = "{leaver} ha interrotto il rapporto dopo che {partner} ha chiesto di tenere il preservativo.",
        removed = "{leaver} ha interrotto il rapporto dopo che {partner} ha tolto il preservativo.",
        refused_generic = "Non c’è stato accordo sul tenere il preservativo.",
        removed_generic = "Una delle due persone ha interrotto il rapporto dopo che è stato tolto il preservativo.",
    },
    ["ja-jp"] = {
        refused = "{partner}にコンドームを着けたままにしてほしいと言われ、{leaver}はその場を離れました。",
        removed = "{partner}がコンドームを外したため、{leaver}はその場を離れました。",
        refused_generic = "コンドームを着けたままにするかどうかで、二人の意見が合いませんでした。",
        removed_generic = "コンドームを外したことで、片方がその場を離れました。",
    },
    ["nl-nl"] = {
        refused = "{leaver} beëindigde de ontmoeting nadat {partner} had gevraagd om het condoom om te laten.",
        removed = "{leaver} beëindigde de ontmoeting nadat {partner} het condoom had afgedaan.",
        refused_generic = "De partners werden het niet eens over het omhouden van het condoom.",
        removed_generic = "Een van de partners beëindigde de ontmoeting nadat het condoom was afgedaan.",
    },
    ["pl-pl"] = {
        refused = "{leaver} kończy zbliżenie po tym, jak {partner} prosi, by nie zdejmować prezerwatywy.",
        removed = "{leaver} kończy zbliżenie, gdy {partner} zdejmuje prezerwatywę.",
        refused_generic = "Nie udało się ustalić, czy prezerwatywa ma zostać na miejscu.",
        removed_generic = "Jedna osoba zakończyła zbliżenie po zdjęciu prezerwatywy.",
    },
    ["pt-br"] = {
        refused = "{leaver} encerrou o encontro depois que {partner} pediu para manter a camisinha.",
        removed = "{leaver} encerrou o encontro depois que {partner} tirou a camisinha.",
        refused_generic = "Não houve acordo sobre manter a camisinha.",
        removed_generic = "O encontro acabou quando uma das pessoas foi embora após a retirada da camisinha.",
    },
    ["pt-pt"] = {
        refused = "{leaver} pôs fim ao encontro depois de {partner} pedir para manter o preservativo posto.",
        removed = "{leaver} pôs fim ao encontro depois de {partner} tirar o preservativo.",
        refused_generic = "Não houve acordo sobre manter o preservativo posto.",
        removed_generic = "Uma das pessoas pôs fim ao encontro depois de o preservativo ser retirado.",
    },
    ["ru-ru"] = {
        refused = "{leaver} прерывает близость после того, как {partner} просит оставить презерватив.",
        removed = "{leaver} прерывает близость, когда {partner} снимает презерватив.",
        refused_generic = "Зои не смогли договориться, оставить ли презерватив.",
        removed_generic = "После снятия презерватива один из партнёров прерывает близость.",
    },
    ["tr-tr"] = {
        refused = "{leaver}, {partner} prezervatifin çıkarılmamasını isteyince yakınlaşmayı bitirdi.",
        removed = "{leaver}, {partner} prezervatifi çıkarınca yakınlaşmayı bitirdi.",
        refused_generic = "Prezervatifin çıkarılmaması konusunda anlaşamadılar.",
        removed_generic = "Prezervatif çıkınca taraflardan biri yakınlaşmayı bitirdi.",
    },
    ["zh-cn"] = {
        refused = "{partner}提出继续使用安全套后，{leaver}结束了这次亲密接触。",
        removed = "{partner}摘掉安全套后，{leaver}结束了这次亲密接触。",
        refused_generic = "双方没能就是否继续使用安全套达成一致。",
        removed_generic = "安全套被摘掉后，其中一方结束了这次亲密接触。",
    },
    ["zh-tw"] = {
        refused = "{partner}提出繼續使用保險套後，{leaver}結束了這次親密接觸。",
        removed = "{partner}拿掉保險套後，{leaver}結束了這次親密接觸。",
        refused_generic = "雙方對於是否繼續使用保險套未能達成共識。",
        removed_generic = "保險套拿掉後，其中一方結束了這次親密接觸。",
    },
}

local aliases = {
    en = "en-us", ko = "ko-kr", zh = "zh-cn", ["zh-hans"] = "zh-cn", ["zh-hant"] = "zh-tw",
}

local function firstName(find, id)
    local ok, name = pcall(function() return find(id):GetFirstName() end)
    if ok and type(name) == "string" and not name:find("%c") and not name:find("[\226][\128][\168\169]") then
        name = name:match("^%s*(.-)%s*$")
        if #name > 0 and #name <= 160 then return name end
    end
end

function M.describe(language, manual, leaver, partner, find)
    local words = translations[aliases[language] or language] or translations["en-us"]
    local kind = manual and "removed" or "refused"
    local names = {leaver=firstName(find, leaver), partner=firstName(find, partner)}
    if names.leaver and names.partner then
        local text = words[kind]:gsub("{(%a+)}", names)
        if #text <= 512 then return text end
    end
    return words[kind .. "_generic"]
end

return M
