// The wrapper every installer story shares: the Installer on its stage and a caption under it.
import { Hint } from '../kit/core/Specimen.jsx';
import { Installer } from './Installer.jsx';

// What a person has typed by the time they reach the later steps.
export const typed = { fullName: 'Ada Lovelace', user: 'ada', userEdited: false, pass: 'Isla-2026!', pass2: 'Isla-2026!', wifi: 'Home 5G' };

export const scenarios = {
  normal: {},
  'no-uefi': { uefi: false },
  'small-disk': { hide: ['nvme0n1', 'sda'], disk: 'mmcblk0' },
  'install-fails': { failAt: 9 },
};

export function InstallerStory({ caption, scenario = 'normal', initial = {}, ...rest }) {
  return (
    <div style={{ display: 'grid', gap: 14, justifyItems: 'center', paddingBottom: 16 }}>
      <Installer key={scenario} {...rest} initial={{ ...scenarios[scenario], ...initial }} />
      {caption ? <Hint>{caption}</Hint> : null}
    </div>
  );
}
