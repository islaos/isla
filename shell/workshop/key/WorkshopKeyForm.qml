// The Workshop page's Steam Web API key form: the shared key form with Steam's words and link.
import QtQuick
import qs.control.forms
import qs.services.workshop
import "../../services/workshop/words.js" as Words

KeyForm {
    service: Workshop
    hint: Words.keyHint()
    placeholder: qsTrId("workshop.workshopKeyForm.steamWebApiKey")
    linkText: qsTrId("workshop.workshopKeyForm.getAKey")
    delay: 0
    onLinkPressed: Workshop.openUrl("https://steamcommunity.com/dev/apikey")
}
