// The line under the password field (shell/services/lock/words.js): what failed, else Caps Lock.

// `failure` ('wrong', 'error' or ''), `caps`.
export function lineOf(failure, caps) {
  if (failure === 'wrong') return { text: 'That password did not work. Try again.', ink: 'var(--isla-danger)' };
  if (failure === 'error') return { text: 'Could not check the password. Try again.', ink: 'var(--isla-danger)' };
  return {
    text: caps ? 'Caps Lock is on' : 'Caps Lock is off',
    ink: caps ? 'var(--isla-warning)' : 'var(--isla-inkFaint)',
  };
}

export function FieldLine({ failure, caps }) {
  const line = lineOf(failure, caps);
  return (
    <div
      role={failure ? 'alert' : 'status'}
      style={{ height: 20, paddingTop: 4, textAlign: 'center', fontSize: 12, color: line.ink }}
    >
      {line.text}
    </div>
  );
}
