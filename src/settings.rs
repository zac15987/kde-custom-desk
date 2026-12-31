//! ~/.config/custom-panel/config.json: read by the `custom-panel` script, written here.
use serde::{Deserialize, Serialize};
use std::{collections::BTreeMap, fs, io, path::{Path, PathBuf}};

/// The same file the `custom-panel` script falls back to, so both sides agree on the defaults.
const DEFAULTS: &str = include_str!("../theme/plasmoid/contents/defaults.json");

#[derive(Clone, Debug, PartialEq, Serialize, Deserialize)]
pub struct Theme {
    pub icon: String,
    pub animate: bool,
    pub idle: bool,
    pub speed: f64,
    pub glow: f64,
    /// seconds between pulses, 0 = never
    pub pulse: u32,
    pub opacity: f64,
}

/// sound of the splash screens, only when they play to their end
#[derive(Clone, Debug, PartialEq, Serialize, Deserialize)]
pub struct Splash {
    pub sound: bool,
    pub volume: f64,
}

/// words in the splash screens and wallpapers. Empty: every design keeps its own title, the system is asked for its name
#[derive(Clone, Debug, PartialEq, Serialize, Deserialize)]
pub struct Words {
    pub title: String,
    pub system: String,
}

impl Words {
    fn clean(&mut self) {
        for (text, most) in [(&mut self.title, 16), (&mut self.system, 20)] {
            let words: String = text.split_whitespace().collect::<Vec<_>>().join(" ");
            *text = words.chars().filter(|c| !c.is_control()).take(most).collect::<String>().trim_end().to_owned();
        }
    }

    /// What to draw: the settings, with the name of the system filled in. `CUSTOM_PANEL_WORDS` replaces the settings, for trying words out.
    pub fn now() -> Self {
        let mut w = std::env::var("CUSTOM_PANEL_WORDS").ok().and_then(|t| serde_json::from_str(&t).ok()).unwrap_or_else(|| Settings::load(&path()).unwrap_or_default().words);
        w.clean();
        if w.system.is_empty() {
            w.system = system_name(&fs::read_to_string("/etc/os-release").unwrap_or_default());
            w.clean();
        }
        w
    }
}

/// "CachyOS Linux" in os-release is CachyOS to everyone
pub fn system_name(os_release: &str) -> String {
    let name = os_release.lines().find_map(|l| l.strip_prefix("NAME=")).unwrap_or("").trim_matches(['"', '\'']);
    let short = name.trim_end_matches(" Linux").trim_end_matches(" GNU/Linux").trim();
    if short.is_empty() { "Linux".to_owned() } else { short.to_owned() }
}

#[derive(Clone, Debug, PartialEq, Serialize, Deserialize)]
pub struct Settings {
    pub fps: u32,
    pub battery_saver: bool,
    pub splash: Splash,
    pub words: Words,
    pub themes: BTreeMap<String, Theme>,
}

impl Default for Settings {
    fn default() -> Self {
        serde_json::from_str(DEFAULTS).expect("defaults.json is valid")
    }
}

impl Settings {
    /// Reads JSON on top of the defaults: a missing or unusable value keeps its default.
    pub fn parse(text: &str) -> Result<Self, serde_json::Error> {
        let user: serde_json::Value = serde_json::from_str(text)?;
        let mut all = serde_json::to_value(Self::default())?;
        merge(&mut all, &user);
        let mut s: Self = serde_json::from_value(all)?;
        s.clamp();
        Ok(s)
    }

    fn clamp(&mut self) {
        self.fps = self.fps.clamp(10, 60);
        self.words.clean();
        self.splash.volume = self.splash.volume.clamp(0.0, 1.0);
        for t in self.themes.values_mut() {
            t.speed = t.speed.clamp(0.2, 3.0);
            t.glow = t.glow.clamp(0.0, 1.0);
            t.opacity = t.opacity.clamp(0.2, 1.0);
            t.pulse = if t.pulse == 0 { 0 } else { t.pulse.clamp(3, 60) };
        }
    }

    pub fn to_json(&self) -> String {
        serde_json::to_string_pretty(self).expect("settings are plain data")
    }

    pub fn load(path: &Path) -> Result<Self, String> {
        match fs::read_to_string(path) {
            Ok(text) => Self::parse(&text).map_err(|e| e.to_string()),
            Err(e) if e.kind() == io::ErrorKind::NotFound => Ok(Self::default()),
            Err(e) => Err(e.to_string()),
        }
    }

    /// Writes a temporary file and renames it, so the script never sees half a file.
    pub fn save(&self, path: &Path) -> io::Result<()> {
        if let Some(dir) = path.parent() {
            fs::create_dir_all(dir)?;
        }
        let tmp = path.with_extension("json.tmp");
        fs::write(&tmp, self.to_json() + "\n")?;
        fs::rename(tmp, path)
    }
}

fn merge(base: &mut serde_json::Value, user: &serde_json::Value) {
    use serde_json::Value::{Bool, Number, Object, String};
    match (base, user) {
        (Object(b), Object(u)) => {
            for (k, v) in b.iter_mut() {
                if let Some(x) = u.get(k) {
                    merge(v, x);
                }
            }
        }
        (b @ Bool(_), Bool(_)) | (b @ String(_), String(_)) => *b = user.clone(),
        // whole-number settings (fps, pulse) only take whole numbers
        (b @ Number(_), Number(n)) if b.is_f64() || n.as_u64().is_some_and(|n| u32::try_from(n).is_ok()) => *b = user.clone(),
        _ => {}
    }
}

fn xdg(name: &str, fallback: &str) -> PathBuf {
    std::env::var_os(name).map(PathBuf::from).filter(|p| p.is_absolute()).unwrap_or_else(|| home().join(fallback))
}

pub fn path() -> PathBuf {
    config_dir().join("custom-panel/config.json")
}

pub fn config_dir() -> PathBuf {
    xdg("XDG_CONFIG_HOME", ".config")
}

pub fn data_dir() -> PathBuf {
    xdg("XDG_DATA_HOME", ".local/share")
}

pub fn home() -> PathBuf {
    std::env::var_os("HOME").map(PathBuf::from).unwrap_or_default()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn defaults_name_real_icons() {
        let js = include_str!("../theme/plasmoid/contents/ui/emblems.js");
        let s = Settings::default();
        assert_eq!(s.themes.keys().collect::<Vec<_>>(), ["boot", "network", "target"]);
        for t in s.themes.values() {
            assert!(js.contains(&format!("id: \"{}\"", t.icon)));
        }
    }

    #[test]
    fn bad_values_keep_their_default() {
        let s = Settings::parse(r#"{"fps":"x","extra":1,"themes":{"target":{"icon":"rings","speed":"fast","pulse":2.5,"glow":7},"z":{}}}"#).unwrap();
        let (b, d) = (&s.themes["target"], Settings::default());
        assert_eq!((b.icon.as_str(), b.speed, b.pulse, b.glow), ("rings", 1.0, 8, 1.0));
        assert_eq!((s.fps, s.themes.len(), &s.themes["network"]), (30, 3, &d.themes["network"]));
    }

    #[test]
    fn pulse_can_be_off_but_not_too_fast() {
        let p = |n: u32| Settings::parse(&format!(r#"{{"themes":{{"network":{{"pulse":{n}}}}}}}"#)).unwrap().themes["network"].pulse;
        assert_eq!((p(0), p(1), p(12), p(999)), (0, 3, 12, 60));
    }

    #[test]
    fn words_are_tidied() {
        let s = Settings::parse("{\"words\":{\"title\":\"  my\\n  arch \",\"system\":5}}").unwrap();
        assert_eq!((s.words.title.as_str(), s.words.system.as_str()), ("my arch", ""));
        assert_eq!(Settings::parse(r#"{"words":{"title":"一二三四五六七八九十一二三四五六七八"}}"#).unwrap().words.title.chars().count(), 16);
    }

    #[test]
    fn systems_have_short_names() {
        for (text, name) in [("NAME=\"CachyOS Linux\"\nID=x", "CachyOS"), ("NAME=\"Arch Linux\"", "Arch"), ("ID=y\nNAME='Debian GNU/Linux'", "Debian"), ("NAME=Fedora Linux", "Fedora"), ("NAME=\"Linux Mint\"", "Linux Mint"), ("", "Linux")] {
            assert_eq!(system_name(text), name);
        }
    }

    #[test]
    fn saves_and_loads() {
        let dir = std::env::temp_dir().join(format!("custom-panel-test-{}", std::process::id()));
        let file = dir.join("sub/config.json");
        assert_eq!(Settings::load(&file).unwrap(), Settings::default());
        let mut s = Settings::default();
        s.themes.get_mut("boot").unwrap().icon = "star".into();
        s.save(&file).unwrap();
        assert_eq!(Settings::load(&file).unwrap(), s);
        fs::write(&file, "{").unwrap();
        assert!(Settings::load(&file).is_err());
        fs::remove_dir_all(dir).unwrap();
    }
}
