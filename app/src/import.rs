use serde::Deserialize;
use std::{fs, io::{self, Read}, path::PathBuf};

#[derive(Clone, Debug, Deserialize)]
pub struct Preset {
    pub name: String,
    pub preamp_db: f32,
    pub bands_db: [f32; 10],
}
impl Preset {
    fn valid(&self) -> bool {
        !self.name.trim().is_empty() && self.name.chars().count() <= 256 &&
        std::iter::once(&self.preamp_db).chain(self.bands_db.iter()).all(|v| v.is_finite() && (-12.0..=12.0).contains(v))
    }
}
#[derive(Debug, Default, Deserialize)]
pub struct Source {
    pub eq_on: Option<bool>,
    pub eq_preamp_db: Option<f32>,
    pub eq_bands_db: Option<[f32; 10]>,
    #[serde(default)]
    pub eq_user_presets: Vec<serde_json::Value>,
}
impl Source {
    pub fn presets(&self) -> Vec<Preset> {
        self.eq_user_presets.iter().filter_map(|v| serde_json::from_value::<Preset>(v.clone()).ok()).filter(Preset::valid).collect()
    }
    pub fn active(&self) -> Option<Preset> {
        let p = Preset { name: "Current Spotifast EQ".into(), preamp_db: self.eq_preamp_db?, bands_db: self.eq_bands_db? };
        p.valid().then_some(p)
    }
}
pub fn path() -> io::Result<PathBuf> {
    let root = std::env::var_os("APPDATA").ok_or_else(|| io::Error::other("APPDATA is unavailable"))?;
    Ok(PathBuf::from(root).join("paolino").join("spotifast").join("config").join("settings.json"))
}
pub fn load() -> io::Result<Source> {
    let mut data = Vec::new();
    fs::File::open(path()?)?.take(4 * 1024 * 1024 + 1).read_to_end(&mut data)?;
    if data.len() > 4 * 1024 * 1024 { return Err(io::Error::other("Spotifast settings file is too large")); }
    let data = data.strip_prefix(&[0xef, 0xbb, 0xbf]).unwrap_or(&data);
    serde_json::from_slice(data).map_err(io::Error::other)
}
#[cfg(test)]
mod tests {
    use super::*;
    #[test] fn imports_named_presets_and_current() {
        let source: Source = serde_json::from_str(r#"{"eq_on":true,"eq_preamp_db":-2,"eq_bands_db":[1,2,3,4,5,6,7,8,9,10],"eq_user_presets":[{"name":"AirPods","preamp_db":-4,"bands_db":[1,2,3,4,5,6,7,8,9,10]},{"name":"bad","preamp_db":99,"bands_db":[0,0,0,0,0,0,0,0,0,0]},{"name":"short","preamp_db":0,"bands_db":[1]}],"other":"ignored"}"#).unwrap();
        let presets = source.presets();
        assert_eq!(presets.len(), 1);
        assert_eq!(presets[0].name, "AirPods");
        assert_eq!(presets[0].preamp_db, -4.0);
        assert_eq!(presets[0].bands_db[9], 10.0);
        assert_eq!(source.active().unwrap().preamp_db, -2.0);
        assert_eq!(source.eq_on, Some(true));
    }
    #[test] fn missing_fields_do_not_overwrite_current() {
        let source: Source = serde_json::from_str("{}").unwrap();
        assert!(source.presets().is_empty());
        assert!(source.active().is_none());
    }
}
