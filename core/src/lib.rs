//! Integration only; upstream DSP modules are fetched by Build.ps1.
pub const NUM_CHANNELS: usize = 2;
pub const SAMPLE_RATE: u32 = 44_100;
pub mod eq;
pub mod limiter;
use serde::{Deserialize, Serialize};
use std::{fs, io, path::PathBuf};
#[derive(Clone, Copy, Debug, Serialize, Deserialize, PartialEq)]
pub struct Settings {
    pub on: bool,
    pub preamp_db: f32,
    pub bands_db: [f32; 10],
    pub balance: f32,
    pub mono: bool,
}
impl Default for Settings {
    fn default() -> Self { Self { on: false, preamp_db: 0., bands_db: [0.;10], balance: 0., mono: false } }
}
impl Settings {
    pub fn clean(self) -> Self {
        fn safe(x: f32, lo: f32, hi: f32) -> f32 { if x.is_finite() { x.clamp(lo, hi) } else { 0. } }
        Self { on: self.on, preamp_db: safe(self.preamp_db,-12.,12.), bands_db: self.bands_db.map(|v|safe(v,-12.,12.)), balance: safe(self.balance,-1.,1.), mono:self.mono }
    }
    pub fn upstream(self) -> eq::EqSettings {
        let s = self.clean();
        eq::EqSettings {on:s.on,preamp_db:s.preamp_db,bands_db:s.bands_db,balance:s.balance,mono:s.mono}
    }
}
pub fn config_path() -> PathBuf {
    PathBuf::from(std::env::var_os("ProgramData").unwrap_or_else(|| r"C:\ProgramData".into())).join("SpotifastEQ").join("settings.json")
}
pub fn read_settings() -> io::Result<Settings> {
    let p = config_path();
    let file = fs::File::open(p)?;
    use std::io::Read;
    let mut data = Vec::new();
    file.take(16385).read_to_end(&mut data)?;
    if data.len() > 16384 { return Err(io::Error::new(io::ErrorKind::InvalidData,"Settings file too large")); }
    serde_json::from_slice::<Settings>(&data).map(Settings::clean).map_err(io::Error::other)
}
pub fn write_settings(s: Settings) -> io::Result<()> {
    write_settings_at(&config_path(), s)
}
fn write_settings_at(p: &std::path::Path, s: Settings) -> io::Result<()> {
    let parent = p.parent().ok_or_else(|| io::Error::other("Invalid config path"))?;
    use std::io::Write;
    use std::sync::atomic::{AtomicU64, Ordering};
    static NEXT: AtomicU64 = AtomicU64::new(0);
    // Setup creates the directory; the controller never runs elevated.
    let metadata = fs::symlink_metadata(parent)?;
    if !metadata.is_dir() || metadata.file_type().is_symlink() {
        return Err(io::Error::other("Invalid settings directory"));
    }
    #[cfg(windows)]
    {
        use std::os::windows::fs::MetadataExt;
        if metadata.file_attributes() & 0x400 != 0 {
            return Err(io::Error::other("Reparse-point settings directory refused"));
        }
    }
    let data = serde_json::to_vec_pretty(&s.clean()).map_err(io::Error::other)?;
    for _ in 0..128 {
        let id = NEXT.fetch_add(1, Ordering::Relaxed);
        let tmp = parent.join(format!("settings-{}-{id}.tmp", std::process::id()));
        let mut file = match fs::OpenOptions::new().write(true).create_new(true).open(&tmp) {
            Ok(file) => file,
            Err(e) if e.kind() == io::ErrorKind::AlreadyExists => continue,
            Err(e) => return Err(e),
        };
        let result = file.write_all(&data).and_then(|_| file.sync_all());
        drop(file);
        let result = result.and_then(|_| fs::rename(&tmp,p));
        if result.is_err() { let _ = fs::remove_file(&tmp); }
        return result;
    }
    Err(io::Error::new(io::ErrorKind::AlreadyExists,"Could not allocate settings temporary file"))
}
#[cfg(test)]
mod integration_tests {
    use super::*;
    #[test] fn settings_save_roundtrip() {
        let dir = std::env::temp_dir().join(format!("spotifast-test-{}-{}", std::process::id(), std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).unwrap().as_nanos()));
        fs::create_dir(&dir).unwrap();
        let p = dir.join("settings.json");
        let s = Settings { on: true, preamp_db: -3., ..Settings::default() };
        write_settings_at(&p,s).unwrap();
        let s2 = Settings { preamp_db: -6., ..s };
        write_settings_at(&p,s2).unwrap();
        assert_eq!(serde_json::from_slice::<Settings>(&fs::read(&p).unwrap()).unwrap(),s2);
        assert_eq!(fs::read_dir(&dir).unwrap().count(),1);
        fs::remove_dir_all(dir).unwrap();
    }
    #[test] fn settings_validation() { let s=Settings{preamp_db:100.,balance:-50.,bands_db:[f32::NAN;10],..Settings::default()}.clean();assert_eq!(s.preamp_db,12.);assert_eq!(s.balance,-1.);assert_eq!(s.bands_db,[0.;10]); }
    #[test] fn original_engine_and_limiter_stereo() {
        let shared=eq::shared(); *shared.lock().unwrap()=Settings{on:true,bands_db:[6.;10],..Settings::default()}.upstream();
        let mut processor=eq::Processor::at_rate(shared,48_000);let mut limiter=limiter::Limiter::new(48_000.);
        let mut data:Vec<f64>=(0..4800).flat_map(|i|{let v=(i as f64*std::f64::consts::TAU*1000./48000.).sin()*0.8;[v,v]}).collect();
        processor.process(&mut data);limiter.process(&mut data,1.);
        assert!(data.iter().all(|s|s.is_finite()&&s.abs()<=1.));assert!(data.chunks_exact(2).all(|x|(x[0]-x[1]).abs()<1e-10));
    }
}
