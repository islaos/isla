// The isla-mail helper process, which never runs while Mail is off.
import Quickshell
import qs.services.core
import qs.services.state

CoreProcess {
    allowed: IslaState.appsEnabled.mail
    held: !IslaState.file.settled
    binary: Quickshell.env("ISLA_MAIL_BIN") || "isla-mail" // i18n: not text
    name: "isla-mail" // i18n: not text
}
