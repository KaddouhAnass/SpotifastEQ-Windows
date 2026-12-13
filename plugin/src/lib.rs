#![allow(deprecated)]
use spotifast_core::{eq, limiter::Limiter, read_settings};
use std::{sync::{Arc,atomic::{AtomicBool,Ordering}},thread::{self,JoinHandle},time::Duration};
use vst::{buffer::AudioBuffer,plugin::{Category,HostCallback,Info,Plugin}};
const CHUNK:usize=1024;
struct Effect { shared:eq::SharedEq, processor:eq::Processor, limiter:Limiter, rate:u32, stop:Arc<AtomicBool>, watcher:Option<JoinHandle<()>>, scratch:[f64;CHUNK*2] }
impl Plugin for Effect {
    fn new(_:HostCallback)->Self {
        let shared=eq::shared();if let Ok(s)=read_settings(){if let Ok(mut g)=shared.lock(){*g=s.upstream();}}
        let stop=Arc::new(AtomicBool::new(false));let signal=stop.clone();let dest=shared.clone();
        let watcher=thread::Builder::new().name("SpotifastEQ settings".into()).spawn(move||{
            let mut last=None;
            while !signal.load(Ordering::Acquire){
                if let Ok(s)=read_settings(){if last!=Some(s){if let Ok(mut g)=dest.lock(){*g=s.upstream();last=Some(s);}}}
                for _ in 0..10 {if signal.load(Ordering::Acquire){return;}thread::sleep(Duration::from_millis(20));}
            }
        }).ok();
        Self{processor:eq::Processor::at_rate(shared.clone(),44_100),shared,limiter:Limiter::new(44_100.),rate:44_100,stop,watcher,scratch:[0.;CHUNK*2]}
    }
    fn get_info(&self)->Info{Info{name:"Spotifast EQ".into(),vendor:"Unofficial Spotifast DSP port".into(),unique_id:i32::from_be_bytes(*b"SfEQ"),category:Category::Effect,inputs:2,outputs:2,parameters:0,presets:0,initial_delay:if self.rate>=44100{(self.rate as f64*0.008).round() as i32}else{0},version:103,..Default::default()}}
    fn set_sample_rate(&mut self,rate:f32){self.rate=if rate.is_finite()&&rate>0.&&rate<=384000.{rate.round() as u32}else{0};let safe=self.rate.max(44100);self.processor=eq::Processor::at_rate(self.shared.clone(),safe);self.limiter=Limiter::new(safe as f64);}
    fn suspend(&mut self){self.processor.reset();self.limiter=Limiter::new(self.rate.max(44100) as f64);}
    fn process(&mut self,buffer:&mut AudioBuffer<f32>){
        let n=buffer.samples();let (inputs,mut outputs)=buffer.split();
        if inputs.len()!=2||outputs.len()!=2 {for c in 0..outputs.len(){for i in 0..n{outputs.get_mut(c)[i]=if c<inputs.len(){inputs.get(c)[i]}else{0.};}}return;}
        if self.rate<44100 {for c in 0..2{outputs.get_mut(c).copy_from_slice(inputs.get(c));}return;}
        for start in (0..n).step_by(CHUNK){let count=(n-start).min(CHUNK);let block=&mut self.scratch[..count*2];
            for (i,frame) in block.chunks_exact_mut(2).enumerate(){for c in 0..2{let v=inputs.get(c)[start+i] as f64;frame[c]=if v.is_finite(){v}else{0.};}}
            self.processor.process(block);self.limiter.process(block,1.);
            for c in 0..2{let out=outputs.get_mut(c);for i in 0..count{let v=block[2*i+c];out[start+i]=if v.is_finite(){v.clamp(-1.,1.) as f32}else{0.};}}
        }
    }
}
impl Drop for Effect{fn drop(&mut self){self.stop.store(true,Ordering::Release);if let Some(t)=self.watcher.take(){let _=t.join();}}}
vst::plugin_main!(Effect);


#[cfg(test)]
mod apo_regression {
    use super::*;
    use std::{ffi::c_void, ptr};
    use vst::api::AEffect;

    extern "C" fn host(_: *mut AEffect, opcode: i32, _: i32, _: isize,
                       _: *mut c_void, _: f32) -> isize {
        if opcode == 1 { 2400 } else { 0 }
    }

    #[test]
    fn apo_host_owned_user_and_485_frame_processing() {
        unsafe {
            let effect = VSTPluginMain(host);
            assert!(!effect.is_null());
            let mut host_storage = [0u64; 64];
            let host_user = host_storage.as_mut_ptr().cast::<c_void>();
            // Equalizer APO assigns this field immediately after plugin creation.
            (*effect).user = host_user;
            let dispatch = (*effect).dispatcher;
            dispatch(effect, 0, 0, 0, ptr::null_mut(), 0.0);
            dispatch(effect, 10, 0, 0, ptr::null_mut(), 44100.0);
            dispatch(effect, 11, 0, 485, ptr::null_mut(), 0.0);
            dispatch(effect, 12, 0, 1, ptr::null_mut(), 0.0);
            dispatch(effect, 71, 0, 0, ptr::null_mut(), 0.0);
            assert_eq!((*effect).numInputs, 2);
            assert_eq!((*effect).numOutputs, 2);
            let n = 485usize;
            let mut heard = false;
            for block in 0..12 {
                let input: Vec<f32> = (0..n).map(|i| {
                    (std::f32::consts::TAU * 1000.0 * (block*n+i) as f32 / 44100.0).sin()*0.02
                }).collect();
                let mut left = vec![f32::NAN; n];
                let mut right = vec![f32::NAN; n];
                let in_ptrs = [input.as_ptr(), input.as_ptr()];
                let mut out_ptrs = [left.as_mut_ptr(), right.as_mut_ptr()];
                ((*effect).processReplacing)(effect, in_ptrs.as_ptr(), out_ptrs.as_mut_ptr(), n as i32);
                assert!(left.iter().chain(right.iter()).all(|x| x.is_finite() && x.abs() <= 1.0));
                heard |= left.iter().chain(right.iter()).any(|x| x.abs() > 1e-7);
                assert_eq!((*effect).user, host_user);
            }
            assert!(heard, "DSP returned silence for a nonzero test tone");
            dispatch(effect, 72, 0, 0, ptr::null_mut(), 0.0);
            dispatch(effect, 12, 0, 0, ptr::null_mut(), 0.0);
            dispatch(effect, 1, 0, 0, ptr::null_mut(), 0.0);
            assert!(host_storage.iter().all(|x| *x == 0));
        }
    }
}
