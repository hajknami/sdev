//! Native Basalt chat for the Claude Agent SDK. This is intentionally a chat,
//! not a replica of the Claude Code terminal UI.
use super::{shell::*, *};
impl Desktop {
    pub fn hybrid_area(&self, window: &Window, cx: &Cx) -> Div {
        let s=&self.s;
        let h=&s.hybrid;
        let dir=basalt_desktop::host::profile().map(|p|p.join("agent").join("claude"));
        let installed=dir.as_ref().is_some_and(|p|p.join("claude-runtime.json").is_file());
        let dsh=dir.as_ref().is_some_and(|p|p.join("dsh-runtime.json").is_file());
        let ready=installed && !s.chat_model().is_empty() && !text(&s.chat.folder["path"]).is_empty();
        let mode=h.permission_mode();
        let cua=h.cua_mode();
        let mode_label=match mode {
            "acceptEdits"=>"Auto edits",
            "bypassPermissions"=>"All tools automatic",
            _=>"Ask before changes",
        };
        let cua_label=match cua {"ask"=>"Ask before computer control","auto"=>"Computer control automatic",_=>"Computer control off"};
        let pulse=(chrono::Utc::now().timestamp_millis()/180)%4;
        let spark=if h.busy { [ACCENT,0xffac78,0xc96b41,0x95604b][pulse as usize] } else { ACCENT };
        let mut area=col().flex_1().min_w_0().min_h_0().items_center();
        let header=row().w_full().gap(px(8.)).px(px(20.)).py(px(8.)).border_b_1().border_color(rgb(LINE))
            .child(label("✳",21.,spark))
            .child(col().flex_1().min_w_0()
                .child(label("Claude agent",15.,FG).font_family("BasaltSemibold"))
                .child(label(if h.active {format!("{} · {}",h.model,mode_label)} else {"Local Basalt inference".into()},12.,SOFT).truncate()))
            .when(h.active,|d|d.child(button(cx,"End session",|s|s.hybrid_stop())));
        area=area.child(header);
        let width=(f32::from(window.viewport_size().width)-160.).clamp(280.,740.);
        if h.busy && self.hybrid_scroll.max_offset().y+self.hybrid_scroll.offset().y<=px(30.) {
            self.hybrid_scroll.scroll_to_bottom();
        }
        let mut transcript=scroll("hybrid-transcript")
            .track_scroll(&self.hybrid_scroll).items_center().w_full().px(px(22.)).py(px(18.));
        if h.entries.is_empty() && !h.active {
            transcript=transcript.child(col().w_full().max_w(px(width)).gap(px(14.)).pt(px(18.))
                .child(label("What are we working on?",24.,FG).font_family("BasaltSemibold"))
                .child(label("The original Claude Code agent, connected to the selected local model.",14.,SOFT))
                .child(label(format!("Project: {}",text(&s.chat.folder["name"])),13.,SECOND))
                .when(!installed && !h.installing,|d|d.child(button(cx,"Install Claude agent",|s|s.hybrid_install("claude"))))
                .when(!dsh && !h.installing,|d|d.child(button(cx,"Install DeepSeek Computer Use",|s|s.hybrid_install("dsh"))))
                .when(h.installing,|d|d.child(label("Installing runtime in profile/agent/claude…",14.,SOFT)))
                .when(installed,|d|d.child(action(cx,"hybrid-mode",
                    control("",format!("Permissions: {mode_label}")).border_1().border_color(rgb(LINE)),|s| {
                        s.hybrid.mode=match s.hybrid.permission_mode() {"default"=>"acceptEdits","acceptEdits"=>"bypassPermissions",_=>"default"};
                    })))
                .when(dsh,|d|d.child(action(cx,"hybrid-cua",
                    control("",cua_label).border_1().border_color(rgb(LINE)),|s| {
                        s.hybrid.cua=match s.hybrid.cua_mode() {"off"=>"ask","ask"=>"auto",_=>"off"};
                    })))
                .when(mode=="bypassPermissions",|d|d.child(label("Automatic mode can execute commands and modify files without confirmation, with your Windows account's privileges. Enable only for a trusted task.",13.,WARN)))
                .when(cua=="auto",|d|d.child(label("Computer Use will have automatic app access until this session ends.",13.,WARN)))
                .child(label("Web search and browsing follow the Basalt Web setting. Restart the session after changing it.",13.,SOFT))
                .when(ready&&!h.installing,|d|d.child(if mode=="bypassPermissions" {
                    button(cx,"Start with unrestricted tools",|s|s.hybrid_start())
                } else {button(cx,"Start session",|s|s.hybrid_start())}))
                .when(installed&&!ready,|d|d.child(label("Choose a project folder in the Basalt chat and load the local engine first.",13.,SOFT)))
            );
        } else {
            transcript=transcript.child(col().w_full().max_w(px(width)).gap(px(17.))
                .children(h.entries.iter().enumerate().map(|(i,e)| {
                    match e.kind {
                        "user"=>col().w_full().items_end().child(label(e.text.clone(),15.,FG)
                            .max_w(relative(0.86)).bg(rgb(0x1e1f23)).px(px(16.)).py(px(10.)).rounded(px(14.))),
                        "answer"=>markdown::message(&e.text,&format!("hybrid-answer-{}-{i}",h.id),false,cx),
                        "tool"=>{
                            let color=match e.status{"done"=>GREEN,"failed"=>RED,"running"=>ACCENT,_=>SOFT};
                            let summary=row().w_full().gap(px(9.)).p(px(8.)).rounded_md().hover(|d|d.bg(rgb(HOVER)))
                                .child(label(if e.expanded {"▾"} else {"▸"},13.,SOFT))
                                .child(label("●",12.,color))
                                .child(label(e.name.clone(),13.,FG).flex_1().truncate())
                                .child(label(e.status,12.,color));
                            col().w_full().gap(px(4.)).border_1().border_color(rgb(LINE)).rounded_md()
                                .child(action(cx,("hybrid-tool",i),summary,move |s| {
                                    if let Some(e)=s.hybrid.entries.get_mut(i){e.expanded=!e.expanded;}
                                }))
                                .when(e.expanded,|d|d.child(div().id(("hybrid-body",i)).max_h(px(280.)).overflow_y_scroll()
                                    .px(px(9.)).pb(px(9.))
                                    .when(!e.input.is_empty(),|d|d.child(label("Input",12.,SOFT)).child(code_block(&e.input)))
                                    .when(!e.output.is_empty(),|d|d.child(label("Result",12.,SOFT)).child(code_block(&e.output)))))
                        },
                        _=>label(e.text.clone(),13.,SOFT),
                    }
                }))
                .when(h.busy || h.active&&!h.ready,|d|d.child(row().gap(px(8.))
                    .child(label("✳",20.,spark))
                    .child(label(if h.status.is_empty() {"Working".to_owned()} else {h.status.clone()},14.,SOFT).flex_1())))
                .when(!h.active,|d|d.child(row().gap(px(8.))
                    .child(label("Session ended",13.,SOFT))
                    .child(button(cx,"New session",|s| {s.hybrid.entries.clear();s.hybrid.error.clear();}))))
            );
        }
        area=area.child(transcript);
        let permissions=&h.permissions;
        let mut compose=col().flex_none().w_full().max_w(px(760.)).px(px(22.)).pb(px(18.)).gap(px(8.));
        if let Some(p)=permissions.first() {
            compose=compose.child(col().w_full().p(px(12.)).gap(px(8.)).rounded_md().bg(rgb(CARD))
                .border_1().border_color(rgb(WARN))
                .child(row().gap(px(8.)).child(icon("hand")).child(label(text(&p["title"]).to_owned(),14.,FG).flex_1())
                    .child(label(format!("{} waiting",permissions.len()),12.,WARN)))
                .child(div().id("hybrid-permission-detail").max_h(px(190.)).overflow_y_scroll().child(code_block(text(&p["detail"]))))
                .when(p["question"]==true,|d|d.child(label("Answer the question (for several questions, enter JSON with question → answer).",12.,SOFT))
                    .child(self.field("hybrid-answer")))
                .when(!h.permission_busy,|d|d.child(row().gap(px(8.))
                    .child(button(cx,"Allow once",|s|s.hybrid_decide(true)))
                    .child(button(cx,"Deny",|s|s.hybrid_decide(false)))))
                .when(h.permission_busy,|d|d.child(label("Sending decision…",13.,SOFT))));
        }
        if !h.error.is_empty() {
            compose=compose.child(div().id("hybrid-error").max_h(px(100.)).overflow_y_scroll()
                .child(label(h.error.clone(),13.,RED)));
        }
        if h.active && h.ready {
            let can_send=!h.busy&&!s.field("hybrid-message").trim().is_empty();
            compose=compose.child(col().w_full().rounded(px(14.)).bg(rgb(CARD)).p(px(12.)).gap(px(8.))
                .child(self.inputs["hybrid-message"].clone())
                .child(row().gap(px(6.))
                    .child(label(mode_label,12.,SOFT))
                    .child(label(" · ",12.,SOFT))
                    .child(label(cua_label,12.,SOFT))
                    .child(div().flex_1())
                    .when(h.busy,|d|d.child(button(cx,"Stop",|s|s.hybrid_interrupt())))
                    .when(can_send,|d|d.child(button(cx,"Send",|s|s.hybrid_send())))));
        }
        if !h.status.is_empty() && !h.busy && !h.active {
            compose=compose.child(label(h.status.clone(),12.,SOFT));
        }
        if !list(&h.services).is_empty() {
            compose=compose.child(row().gap(px(8.)).flex_wrap().children(list(&h.services).iter().map(|m| {
                let color=if m["status"]=="connected"{GREEN}else{WARN};
                label(format!("{}: {}",text(&m["name"]),text(&m["status"])),12.,color)
            })));
        }
        area.child(compose)
    }
}
