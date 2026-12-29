'use strict';
// Only actions not already painted by the daily renderer need a scene row.
// Each cue specifies a gesture and (where applicable) the object in the hands.
// Different costumes of one resident share the same directions and choreography.
const paired = new Set('ana artie freya jasper evarra ixali job quill stu tavrin wren'.split(' '));
const common = {
 laugh:'laugh', sad:'sad', jump:'jump', gift:'offer parcel', dance:'dance',
 jumping_jacks:'exercise', sleep:'sleep'
};
const roles = {
 evarra: {
  flower_crown:'offer garland', hive_gate:'work latch', serve_cake:'offer cake'
 },
 ixali: {
  paired_pauldrons:'show armor', shield_oath:'lift shield', star_pendant:'offer pendant'
 },
 job: {
  brace:'brace', oar_charm:'offer oar', row:'row', crack_geode:'hammer'
 },
 kit: {
  badge:'cap badge', cap_jump:'cap jump', cap_wait:'cap wait', officer_salute:'cap salute',
  stamp:'cap stamp', blanket_cup:'hold mug', helmet:'show helmet', return_helmet:'offer helmet',
  log_beacon:'write slate', observe_beacon:'watch', point:'point', poster:'show poster',
  race_start:'ready', race_run:'run'
 },
 maren: {
  give_stim:'offer stim', let_go:'release', mix_stim:'work stim', pour_tea:'tilt teapot',
  steady_pip:'comfort', lantern:'light'
 },
 merrow: {
  flush_filter:'work filter', hold_tea:'hold mug', patch_membrane:'work cloth',
  scrub:'work brush', seedling:'show seedling', tune_strip:'work slate',
  water_tomato:'tilt can', bluebark:'offer bark'
 },
 moro: {ring_bell:'ring bell', fish:'cast rod'},
 nub: {
  floor_draw:'lap drawing', give_drawing:'offer drawing', mount_label:'lift board', present_frame:'show frame'
 },
 owen: {
  lantern:'light', present_compendium:'offer book', teach:'show book', write_manuscript:'write ledger'
 },
 pip: {
  carry:'hold package', hide_rocket:'hide rocket', lantern:'light', lost_and_found:'show package',
  present_rocket:'lift rocket', search_register:'write ledger', whistle:'whistle'
 },
 quill: {
  bookmark:'offer ribbon', charm:'show pendant', collect_vials:'hold vials', label_sample:'work vials', treat:'work stim'
 },
 rusk: {
  fix_lamp:'work lamp', give_seeds:'offer seeds', hang_sign:'lift sign', raise_reserve:'lift bottle',
  seated_ledger:'write ledger', seated_write:'write paper', show_sign:'show sign',
  tell_tale:'point', unwrap_sign:'open sign'
 },
 saffi: {
  carry_basket:'hold basket', carry_broth:'hold bowl', hold_kettle:'hold teapot',
  hold_signup:'hold ledger', offer_basket:'offer basket', reassure:'comfort', set_broth:'lower bowl',
  signup:'write ledger', trace_handprint:'work print'
 },
 sesska: {
  anniversary_dance:'dance', cut_bolt:'work bolt', display_skein:'show spool', fit_cuffs:'work cuff',
  hold_bolt:'hold bolt', hold_sheet:'hold cloth', inspect_jacket:'show coat', listen_box:'listen',
  mend_jacket:'work coat', offer_linen:'offer bolt', reel_silk:'work spool', repair_suit:'work suit',
  return_jacket:'offer coat', show_pattern:'show pattern', weave_linens:'write bolt', hold_picnic:'hold basket'
 },
 stu: {
  bashful:'shy', celebrate_bell:'lift silver', nudge_duffel:'lower case', offer_silver_bell:'offer silver',
  read_nameplate:'show plaque', rub_neck:'shy', sofa_blush:'shy', sofa_cocoas:'hold cocoa', sofa_offer:'offer cocoa',
  sofa_sad:'sad', sofa_sip:'sip mug', straighten_collar:'collar', fitting:'collar', try_uniform:'collar',
  welcome_picnic:'offer basket', hold_luggage:'hold case'
 },
 tarbesh: {
  bless_couple:'bless', catalogue:'write ledger', guide_case:'point', hear_crystals:'listen',
  hold_assignment:'hold paper', hold_plaque:'hold plaque', hold_teas:'hold cocoa',
  inspect_alloy:'show ingot', invite_donation:'offer chest', kneel_plaque:'kneel plaque',
  kneel_slate:'kneel slate', leave_tea:'lower cup', listen_summons:'listen', mount_plaque:'lift plaque',
  offer_astrolabe:'offer orrery', offer_crest:'offer crest', officiate:'hold book', put_slate_away:'hide slate',
  raise_tea:'lift cup', read_assignment:'show paper', reply_temple:'write slate', send_catalogue:'offer ledger',
  show_plaque:'show plaque', slip_astrolabe:'lower orrery', speak_oath:'oath book', testify:'pledge',
  trace_line:'write map', turn_astrolabe:'turn orrery'
 },
 tavrin: {
  derby_fish:'cast rod',
  bashful:'shy', carve_mark:'work shaft', derby_wave:'wave', guard_friend:'guard spear',
  hear_vzzket:'listen', help_repair:'work spanner', hold_shaft:'hold shaft', hold_spear:'hold spear',
  keep_watch:'watch', loose_head:'turn spear', offer_first_spear:'offer spear', relieved:'relief',
  remember_home:'pledge', show_first_spear:'show spear', show_mark:'show shaft',
  steady_breath:'breathe', trace_pod:'work plate'
 },
 tikka: {
  anniversary_dance:'dance', bag_wave:'wave bag', build_music_box:'work music', check_fuel:'show gauge',
  check_lamp:'work lamp', doze_drone:'sleep', fit_regulator:'work regulator', fit_sensor:'work gauge',
  go_home:'wave', hold_coffee:'hold mug', hold_toolbag:'hold bag', inspect_coupling:'turn regulator',
  mend_suit:'work suit', offer_regulators:'offer regulator', raise_glass:'lift glass', remember_jorvik:'pledge',
  repair_kettle:'work teapot', repair_quote:'show ledger', show_code:'show slate', show_music_box:'show music',
  show_projector:'show projector', signal_turn:'point', signoff:'write ledger', test_sleeve:'show suit',
  torn_suit:'hold suit', trim_manifold:'turn wrench', wind_music_box:'turn music', wipe_hands:'work cloth'
 },
 tobbin: {
  admire_seedling:'show seedling', carry_cots:'hold cot', carve_ship:'work ship', dry_nub:'lower towel',
  explain_joint:'show joint', family_greeting:'wave', fit_nameplate:'work plaque', hide_ship:'hide ship',
  hold_branch:'hold branch', hold_ship:'hold ship', hold_towel:'hold towel', inscribe_ship:'write ship',
  inspect_break:'turn joint', listen_creak:'listen', make_bed:'lower cloth', offer_chair:'offer chair',
  pin_chair:'work chair', place_ship:'lower ship', show_plans:'show plans', smell_branch:'lift branch',
  trace_frame:'work frame', watch_branch:'show branch', hold_picnic:'hold basket'
 },
 vzzket: {
  bedroll_watch:'breathe', accept_reserve:'hold bottle', cavern_map:'show map', feel_stone:'work rock', guard_kit:'guard spear',
  guard_quill:'guard spear', hear_sensor:'listen', hold_blessing:'hold ribbon', hold_bundle:'hold bundle',
  hold_spear:'hold spear', kneel_blessing:'kneel ribbon', lantern_watch:'hold lamp', lend_spear:'offer spear',
  lend_sword:'offer sword', listen_speaker:'listen', maintain_spear:'turn spear', offer_first_spear:'offer spear',
  open_kit:'open chest', quiet_watch:'watch', remember_tzzar:'pledge', share_flask:'offer bottle',
  show_choices:'show weapons', signal_wait:'halt', spot_spiders:'point', study_shell:'show shell',
  thank_sara:'pledge', turn_whetstone:'work rock', unbolt_gate:'turn latch',
  unwrap_keepsake:'open bundle', watch_door:'watch', watch_practice:'point'
 },
 wren: {
  derby_fish:'cast rod',
  brace_ledge:'brace', derby_ready:'ready', draw_shore:'write drawing', ears_back:'shy',
  hold_map:'hold map', hold_pack:'hold pack', hold_frame:'hold frame', invite_walk:'point',
  lap_map:'lap map', lap_wave:'lap_wave', offer_framed_map:'offer frame', pack_for_two:'work pack',
  press_lily:'work flower', quiet_date:'breathe', scramble_down:'scramble', share_sunset:'comfort',
  show_lily:'offer flower', show_old_trail:'write map', show_shore:'show drawing', sight_sun:'watch',
  sit_in_moss:'lap_idle', trace_blank:'write paper', unroll_map:'open map', wince:'wince'
 },
 zaas: {
  bump_scrubber:'work filter', cast_line:'cast rod', check_sonar_crate:'work crate',
  count_descent:'point', dive_in:'dive', haul_crate:'lift crate', hear_tide:'listen',
  hold_boots:'hold boots', hold_crate:'hold crate', hold_helmet:'hold helmet', hold_receiver:'hold gauge',
  inspect_winch:'turn wrench', lower_bell:'lower bell', name_the_deep:'wet_pledge', offer_earpiece:'offer earpiece',
  offer_lure:'offer lure', pin_badge:'work badge', present_rod:'show rod', quiet_pipes:'listen',
  record_heartbeat:'write gauge', replace_hat:'hat', retrieve_hat:'lift hat', safety_report:'show ledger',
  salute:'salute', surface:'surface', try_helmet:'lift helmet', wear_helmet:'diver',
  wet_laugh:'wet_laugh', wet_stand:'wet', wet_talk:'wet_talk'
 }
};
// These cues survive a walk command. Use the same hand-held prop as at rest.
const carries = {
 kit:'cap_wait race_run', sesska:'hold_bolt hold_picnic', tikka:'hold_toolbag hold_coffee torn_suit',
 stu:'hold_luggage', saffi:'carry_basket carry_broth', vzzket:'hold_spear lantern_watch hold_bundle hold_blessing',
 tobbin:'hold_ship hold_branch hold_towel carry_cots hold_picnic', tavrin:'hold_spear',
 wren:'hold_map hold_pack hold_frame', zaas:'hold_helmet wear_helmet hold_crate hold_receiver hold_boots',
 tarbesh:'hold_plaque'
};
function catalog(a) {
 const cues={...common,...roles[a.actor]};
 if(paired.has(a.actor))cues.kiss='kiss';
 if(cues.lantern){
  cues.lantern_sad='light_sad';
  cues.lantern_talk='light_talk'
 }
 return {cues,carry:carries[a.actor]?.split(' ')||[]};
}
module.exports={catalog,paired};
