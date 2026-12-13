#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]
mod import;
use eframe::egui::{self, Color32, Pos2, Stroke, Vec2};
use spotifast_core::{eq, read_settings, write_settings, Settings};
use std::time::{Duration, Instant};
const ACCENT: Color32 = Color32::from_rgb(79, 220, 148);
const LABELS: [&str; 10] = ["60", "170", "310", "600", "1k", "3k", "6k", "12k", "14k", "16k"];
struct App { settings: Settings, saved: Settings, status: String, last_save: Instant, dirty: bool, imported: Vec<import::Preset>, import_status: String }
impl App {
    fn new(cc: &eframe::CreationContext<'_>) -> Self {
        let mut style=(*cc.egui_ctx.style()).clone();style.visuals=egui::Visuals::dark();style.visuals.panel_fill=Color32::from_rgb(20,24,28);style.visuals.selection.bg_fill=Color32::from_rgb(26,110,75);style.spacing.item_spacing=Vec2::new(10.,10.);cc.egui_ctx.set_style(style);
        let (s,msg)=match read_settings(){Ok(s)=>(s,"Settings loaded. Audio host connection is not verified.".into()),Err(e)=>(Settings::default(),format!("No saved settings loaded: {e}"))};
        let mut app = Self{settings:s,saved:s,status:msg,last_save:Instant::now(),dirty:false,imported:Vec::new(),import_status:String::new()};
        app.refresh_presets();
        app
    }
    fn refresh_presets(&mut self) {
        match import::load() {
            Ok(source) => {
                let all = source.eq_user_presets.len();
                self.imported = source.presets();
                self.import_status = format!("{} saved Spotifast presets loaded ({} invalid skipped).", self.imported.len(), all - self.imported.len());
            }
            Err(e) => { self.import_status = format!("Could not read installed Spotifast settings: {e}. Previous imported list retained."); }
        }
    }
    fn import_current(&mut self) {
        match import::load() {
            Ok(source) => match source.active() {
                Some(p) => {
                    self.settings.preamp_db = p.preamp_db;
                    self.settings.bands_db = p.bands_db;
                    if let Some(on) = source.eq_on { self.settings.on = on; }
                    self.save();
                    self.import_status = "Copied current Spotifast EQ values (including EQ on/off if present).".into();
                }
                None => self.import_status = "No valid current EQ values found in Spotifast settings.".into(),
            },
            Err(e) => self.import_status = format!("Could not import current EQ: {e}"),
        }
    }
    fn save(&mut self) { self.last_save=Instant::now();match write_settings(self.settings){Ok(())=>{self.saved=self.settings;self.dirty=false;self.status="Saved. Changes reach loaded effect on its next refresh.".into();},Err(e)=>{self.status=format!("Could not save: {e}. Run the installation script first.");self.dirty=false;}} }
    fn curve(&self, ui:&mut egui::Ui) {
        let (r,_)=ui.allocate_exact_size(Vec2::new(ui.available_width(),128.),egui::Sense::hover());let p=ui.painter_at(r);p.rect_filled(r,8.,Color32::from_rgb(12,17,20));let inner=r.shrink2(Vec2::new(12.,10.));
        let x=|hz:f32|inner.left()+((hz/20.).ln()/(1000.0_f32).ln())*inner.width();let y=|db:f32|inner.center().y-db.clamp(-30.,30.)/60.*inner.height();
        for db in [-24.,-12.,0.,12.,24.] {p.line_segment([Pos2::new(inner.left(),y(db)),Pos2::new(inner.right(),y(db))],Stroke::new(1_f32,if db==0.{Color32::from_gray(90)}else{Color32::from_gray(35)}));}
        for hz in eq::BANDS {p.line_segment([Pos2::new(x(hz),inner.top()),Pos2::new(x(hz),inner.bottom())],Stroke::new(1_f32,Color32::from_gray(35)));}
        let curve=self.settings.upstream().curve();let points=(0..=240).map(|i|{let hz=20.*1000.0_f32.powf(i as f32/240.);let db=if self.settings.on{curve.db_at(hz)}else{0.};Pos2::new(x(hz),y(if db.is_finite(){db}else{0.}))}).collect();p.add(egui::Shape::line(points,Stroke::new(2_f32,ACCENT)));
    }
}
impl eframe::App for App {
    fn update(&mut self,ctx:&egui::Context,_:&mut eframe::Frame){
        egui::CentralPanel::default().show(ctx,|ui|{
            ui.horizontal(|ui|{ui.heading(egui::RichText::new("SPOTIFAST  /  EQ").color(ACCENT).size(25.));ui.label("WINDOWS  •  STEREO");});
            ui.label("Original Spotifast DSP • Independent Windows controller");ui.separator();
            ui.horizontal(|ui|{
                ui.checkbox(&mut self.settings.on,"Equalizer on");
                let imported_match = self.imported.iter().find(|p| p.bands_db == self.settings.bands_db && p.preamp_db == self.settings.preamp_db);
                let has_imported_match = imported_match.is_some();
                let name = imported_match.map(|p| format!("{} (Spotifast)", p.name)).unwrap_or_else(|| eq::PRESETS.iter().find(|p|p.bands_db==self.settings.bands_db).map(|p|p.name.to_owned()).unwrap_or_else(|| "Custom".into()));
                egui::ComboBox::from_id_salt("preset").selected_text(name).width(245.).show_ui(ui,|ui|{
                    ui.strong("Factory presets");
                    for p in eq::PRESETS {if ui.selectable_label(!has_imported_match && p.bands_db==self.settings.bands_db,p.name).clicked(){self.settings.bands_db=p.bands_db;self.settings.on=true;}}
                    ui.separator();ui.strong("My Spotifast presets");
                    for p in &self.imported {
                        if ui.selectable_label(p.bands_db==self.settings.bands_db && p.preamp_db==self.settings.preamp_db, p.name.as_str()).clicked(){self.settings.bands_db=p.bands_db;self.settings.preamp_db=p.preamp_db;self.settings.on=true;}
                    }
                    if self.imported.is_empty(){ui.label("No saved personal presets found.");}
                });
                if ui.button("Reset all").clicked(){self.settings=Settings{on:true,..Settings::default()};}
                if ui.button("Save now").clicked(){self.save();}
            });
            ui.horizontal(|ui| {
                if ui.button("Refresh Spotifast presets").clicked(){self.refresh_presets();}
                if ui.button("Copy current Spotifast EQ").clicked(){self.import_current();}
            });
            ui.label(&self.import_status);
            ui.label(egui::RichText::new("FREQUENCY RESPONSE  •  44.1 kHz REFERENCE  •  ±30 dB DISPLAY").small());self.curve(ui);
            ui.horizontal(|ui|{
                ui.spacing_mut().slider_width=155.;
                ui.vertical(|ui|{ui.label("PRE");ui.add(egui::Slider::new(&mut self.settings.preamp_db,-12.0..=12.0).vertical().step_by(0.1).show_value(false));ui.label(format!("{:+.1}",self.settings.preamp_db));});
                ui.separator();
                for (i,label) in LABELS.iter().enumerate(){ui.vertical(|ui|{ui.set_min_width(50.);ui.label(*label);ui.add(egui::Slider::new(&mut self.settings.bands_db[i],-12.0..=12.0).vertical().step_by(0.1).show_value(false));ui.label(format!("{:+.1}",self.settings.bands_db[i]));});}
            });
            ui.separator();ui.horizontal(|ui|{ui.label("Balance");ui.add(egui::Slider::new(&mut self.settings.balance,-1.0..=1.0).step_by(0.01));if ui.button("Center").clicked(){self.settings.balance=0.;}ui.checkbox(&mut self.settings.mono,"Mono");});
            ui.label("Original look-ahead limiter: always on when the effect is loaded. EQ off leaves balance, mono and limiter active.");
            if self.settings!=self.saved && !self.dirty && self.status.starts_with("Could not save") { /* explicit retry */ } else if self.settings!=self.saved { self.dirty=true; }
            if self.dirty && self.last_save.elapsed()>=Duration::from_millis(180){self.save();}
            ui.separator();ui.label(&self.status);
            ui.horizontal(|ui|{ui.hyperlink_to("Original source / MIT license","https://github.com/crmne/spotifast");ui.hyperlink_to("Equalizer APO host","https://sourceforge.net/projects/equalizerapo/");});
            ui.label(egui::RichText::new("Close the controller anytime; the loaded effect retains saved settings. Disable/remove its APO filter for full bypass.").small().color(Color32::LIGHT_GRAY));
        });
        if self.dirty {ctx.request_repaint_after(Duration::from_millis(180));}
    }
}
impl Drop for App {fn drop(&mut self){if self.dirty{let _=write_settings(self.settings);}}}
fn main()->eframe::Result<()> {eframe::run_native("Spotifast EQ — Windows controller",eframe::NativeOptions{viewport:egui::ViewportBuilder::default().with_inner_size([850.,680.]).with_min_inner_size([810.,650.]),..Default::default()},Box::new(|cc|Ok(Box::new(App::new(cc)))))}
