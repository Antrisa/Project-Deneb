'use strict';
// The schedule names are shared with scripts/map_data.gd. Keep the resident's
// own occupation when a generic 'work' stop has no directional action row.
const primary={
 ana:'tune',artie:'knots',bram:'restock',corvin:'arrange',eshu:'mail',evarra:'mix',
 freya:'weld',garo:'watch',garrick:'ledger',ilvessa:'write',ixali:'polish',
 jasper:'cook',job:'mine',kit:'toy',maren:'treat',merrow:'valve',moro:'pour',nub:'draw',
 okko:'chop',ooma:'beckon',owen:'shelve',pip:'hologame',quill:'sort',rusk:'wipe',
 saffi:'sweep',sesska:'weave',stu:'luggage',tarbesh:'study',tavrin:'drill',tikka:'console',
 tobbin:'build',vzzket:'guard',wren:'sketch',zaas:'survey',
 guest_01:'read',guest_02:'hologame',guest_03:'bell',guest_04:'observe',guest_05:'ledger',
 guest_06:'chart',guest_07:'write',guest_08:'weave',guest_09:'sketch',guest_10:'mail'
};
const alias={rest:'idle',relax:'idle',recover:'idle',bench:'idle',walk_stop:'idle',chat:'talk',
 valve_d:'valve',valve_l:'valve',browse:'read',sit:'idle',stand:'idle',read_log:'read',
 catalogue:'ledger',count_stock:'ledger',count_scrip:'ledger',post_contract:'write',
 show_sapphire:'beckon',check_lamp:'lamp',inspect_lamp:'lamp',study_crystal:'appraise',
 check_beacon:'console',check_seal:'survey',model_ship:'toy',gumbo:'eat',quiet_ground:'ponder',
 hot_tea:'drink',pour_tea:'pour',study_shard:'appraise',scan:'survey',medkit:'treat',forge:'hammer',
 watch_ships:'observe',checklist:'ledger',scout_knots:'knots',sketch_moss:'sketch',show_plant:'herbs',
 stir_soup:'mix',serve_plate:'serve',hold_picnic:'eat',watch_freighters:'observe',people_watch:'watch',
 hold_luggage:'luggage',hold_duffel:'luggage',greet_guests:'wave',home_bench:'build',garden_sketch:'sketch',
 launch_console:'console',listen_core:'survey',fab_bench:'build',repair_bench:'tinker',picnic:'eat',
 stew_at_wall:'eat',practice_stance:'spar',tell_true_story:'talk',listen_stage:'watch',study_relic:'appraise',
 respect_cleric:'ponder',holo_darts:'darts',trail_notes:'write',flower_survey:'herbs',corridor_survey:'survey',
 station_survey:'survey',window_survey:'observe',village_survey:'chart',draw_falls:'sketch',watch_water:'watch',
 listen_hatch:'watch',sound_pipes:'valve',log_readings:'ledger',visit_waterfront:'watch',lake_watch:'watch',
 observe_falls:'observe',polish_buckle:'polish',shore_lunch:'eat',weigh:'counter',sharpen:'polish',
 measure_rail:'measure',plate:'serve',taste:'eat',toss:'cook',wash:'wipe',stack:'crate',wrap_parcel:'mail',pack_case:'luggage'};
const special=['sleep','jacks','dance'];
const extra={
 bram:['counter'],eshu:['crate','write'],corvin:['ledger','lamp'],evarra:['knead'],
 garo:['lamp','appraise'],garrick:['survey','toy'],ilvessa:['console','pour'],ixali:['hammer','appraise'],
 jasper:['cut','serve','wipe','knead'],job:['borer','ponder'],kit:['survey'],maren:['survey','chart'],
 okko:['measure','saw','crate','polish'],ooma:['appraise','ledger','mail','luggage'],owen:['ledger','observe'],
 pip:['observe','ledger','knots'],quill:['sketch','herbs'],saffi:['mix','serve','observe'],sesska:['observe'],
 stu:['observe','watch'],tarbesh:['pray','observe'],tavrin:['spar','observe'],tikka:['survey','build','observe'],
 tobbin:['measure','observe'],vzzket:['spar','watch','appraise','ponder','darts'],
 wren:['write','herbs','survey','observe','chart','watch','check_case','fish'],
 zaas:['watch','valve','ledger','polish','test_current']
};
const activities=a=>[...new Set(['idle','talk','wave','eat','drink','read',primary[a.actor],
 ...a.acts,...(extra[a.actor]||[]),...(a.actor.startsWith('guest_')?['observe']:[])].map(x=>alias[x]||x).filter(x=>!special.includes(x)))];
// Durations in milliseconds. Slow the approach or hold on the beat where
// the hand meets the prop, then let the arm settle before it goes again.
const tempos={
 idle:[[0,900],[1,630],[3,105],[1,160],[0,1300],[4,200],[5,460],[4,175],[0,940],[2,110],[0,520],[1,870],[0,460]],
 talk:[390,115,175,150,110,410],wave:[680,150,290,180,115,420],
 eat:[620,195,170,160,310,480],drink:[820,200,200,275,230,350],
 read:[1240,380,230,160,200,820],study:[810,310,240,225,180,710],
 hammer:[485,175,225,115,115,230],mine:[610,230,235,125,130,320],chop:[660,275,310,110,140,380],
 build:[660,220,180,130,150,240],drill:[375,190,155,120,215,280],spar:[410,190,190,130,200,300],
 bell:[1200,235,130,150,215,490],luggage:[650,250,160,580,240,265],
 cook:[480,210,130,160,140,340],mix:[220,175,220,160,230,210],
 weld:[650,180,160,125,180,420],sweep:[520,200,160,275,225,260],
 watch:[1120,240,260,910,300,260],observe:[810,270,310,1250,310,270],stargaze:[1220,235,400,1220,450,390],
 play:[480,180,165,130,165,170],toy:[660,180,250,470,235,275],
 pour:[680,315,255,450,320,410],fish:[1180,460,260,250,250,810],
 default:[690,240,215,320,210,380]
};
const timing=Object.fromEntries(Object.entries(tempos).map(([name,t])=>[name,t.map((v,i)=>Array.isArray(v)?v:[i,v])]));
module.exports={activities,primary,alias,special,timing};
