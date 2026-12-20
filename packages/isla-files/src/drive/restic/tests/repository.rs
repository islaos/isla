// Tests of the repository made on first use.

use super::*;

#[test]
fn makes_the_repository_once() {
    let dir = tempfile::tempdir().unwrap();
    let restic = super::super::local(dir.path());
    assert!(!restic.exists().unwrap());
    // Two first runs at once: one makes it, the other finds it made.
    let racing: Vec<_> = (0..2)
        .map(|_| {
            let restic = restic.clone();
            std::thread::spawn(move || restic.ensure())
        })
        .collect();
    for run in racing {
        assert_eq!(run.join().unwrap(), Ok(()));
    }
    assert!(restic.exists().unwrap() && dir.path().join("repo/config").is_file());
    assert_eq!(std::fs::read_dir(dir.path().join("repo/keys")).unwrap().count(), 1);
    restic.ensure().unwrap();
    std::fs::write(dir.path().join("wrong"), "not it").unwrap();
    let wrong = Restic { password_file: dir.path().join("wrong"), ..restic };
    assert_eq!(wrong.exists(), Err(Failure::Error(WRONG_PASSWORD.into())));
    assert_eq!(wrong.ensure(), Err(Failure::Error(WRONG_PASSWORD.into())));
}
