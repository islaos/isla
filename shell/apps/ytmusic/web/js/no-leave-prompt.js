/* Never asks "leave this page?": the page's beforeunload handlers can no longer hold a navigation. */

// The player's controller asks before the page goes away while a song
// plays (its warnOnTabCloseIfPlaying on window's beforeunload), and
// signing in to Google navigates away mid-song. Listener order cannot
// beat it (it registers first, and the engine runs window's listeners
// in that order whatever the phase), so the two ways a handler holds the
// navigation, preventDefault() and a returnValue, do nothing on a
// BeforeUnloadEvent while this runs; the prototype is restored on
// dispose. Uses the app's core.js `cleanups`.

const unloadProto = BeforeUnloadEvent.prototype;
const unloadReturnValue = Object.getOwnPropertyDescriptor(unloadProto, "returnValue");

Object.defineProperty(unloadProto, "preventDefault", { configurable: true, writable: true, value() {} });
Object.defineProperty(unloadProto, "returnValue", { configurable: true, get: () => "", set() {} });

cleanups.push(() => {
    delete unloadProto.preventDefault;
    if (unloadReturnValue)
        Object.defineProperty(unloadProto, "returnValue", unloadReturnValue);
    else
        delete unloadProto.returnValue;
});
