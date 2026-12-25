// The page of each step, by id.
import { Account } from './Account.jsx';
import { Disk } from './Disk.jsx';
import { Keyboard } from './Keyboard.jsx';
import { Language } from './Language.jsx';
import { Network } from './Network.jsx';
import { Partitions } from './Partitions.jsx';
import { Summary } from './Summary.jsx';
import { TimeZone } from './TimeZone.jsx';

export const pages = {
  language: Language,
  keyboard: Keyboard,
  timezone: TimeZone,
  network: Network,
  disk: Disk,
  partitions: Partitions,
  account: Account,
  summary: Summary,
};
