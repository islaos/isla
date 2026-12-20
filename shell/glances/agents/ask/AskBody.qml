pragma ComponentBehavior: Bound

// The body of an ask card: a permission or a question body for the prompt, with their number keys.
import QtQuick

// Active only while there is a prompt. `restart` drops the loaded body so
// a new request starts clean; `pick` answers a number key and tells
// whether a body took it.
Loader {
    id: root

    property var prompt: null
    property var agent: null
    property bool busy: false

    signal answer(var args)

    function restart() {
        active = false;
        active = Qt.binding(() => root.prompt !== null);
    }

    function pick(n) {
        const asked = item as QuestionBody;
        const allowed = item as PermissionBody;
        if (asked)
            asked.pick(n);
        else if (allowed)
            allowed.pick(n);
        return asked !== null || allowed !== null;
    }

    active: prompt !== null
    sourceComponent: prompt && prompt.kind === "question" ? question : permission

    Component {
        id: permission

        PermissionBody {
            prompt: root.prompt
            busy: root.busy
            onAnswer: args => root.answer(args)
        }
    }

    Component {
        id: question

        QuestionBody {
            prompt: root.prompt
            provider: root.agent ? root.agent.providerLabel : "the agent"
            busy: root.busy
            onAnswer: args => root.answer(args)
        }
    }
}
