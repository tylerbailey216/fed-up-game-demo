"""Validate a saved state, mirror D:, publish it, and verify the matching live build.

--watch publishes only after 20 seconds without a source save. Source changes
during validation cancel that attempt; a failing project never replaces the live demo.
"""
import argparse,datetime,hashlib,json,os,re,subprocess,time,urllib.request
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
GODOT=ROOT/'tools/Godot_v4.5.1-stable_win64_console.exe'
HELPER='C:/Users/Admin/AppData/Local/GitHubDesktop/app-3.5.2/resources/app/git/mingw64/bin/git-credential-manager.exe'
GIT=['git','-c','safe.directory='+ROOT.as_posix()]
REMOTE='https://api.github.com/repos/tylerbailey216/fed-up-game-demo'
SITE='https://tylerbailey216.github.io/fed-up-game-demo/'
STATUS=ROOT/'docs/save-state-status.json'

def write_status(phase,**data):
    value={'phase':phase,'at':datetime.datetime.now(datetime.timezone.utc).isoformat(),**data}
    STATUS.write_text(json.dumps(value,indent=2));print(json.dumps(value),flush=True)

def run(command,env=None):
    result=subprocess.run([str(x) for x in command],cwd=ROOT,env=env,capture_output=True,text=True,encoding='utf-8',errors='replace')
    output=result.stdout+result.stderr
    if result.returncode or 'SCRIPT ERROR:' in output or 'Parse Error:' in output or 'TEST FAIL' in output:
        raise RuntimeError('Command failed: '+str(command[0])+'\n'+output[-5000:])
    return result.stdout.strip()

def source_id():
    names=run(GIT+['ls-files','--cached','--others','--exclude-standard']).splitlines()
    digest=hashlib.sha256()
    for name in sorted(set(names)):
        name=name.strip('"')
        if name=='data/build_version.json':continue
        path=ROOT/name
        if path.is_file():digest.update(name.encode());digest.update(path.read_bytes())
    return digest.hexdigest()[:12]

def auth():
    result=subprocess.run(GIT+['-c','credential.helper=','-c','credential.helper='+HELPER,'credential','fill'],input='protocol=https\nhost=github.com\n\n',cwd=ROOT,text=True,capture_output=True,check=True)
    return dict(line.split('=',1) for line in result.stdout.splitlines() if '=' in line)['password']

def verify_deployment(commit,identity):
    token=auth()
    for attempt in range(90):
        request=urllib.request.Request(REMOTE+'/actions/runs?per_page=8',headers={'Authorization':'Bearer '+token,'User-Agent':'FedUp-Driver-state-sync','Accept':'application/vnd.github+json'})
        with urllib.request.urlopen(request,timeout=30) as response:runs=json.load(response)['workflow_runs']
        match=next((r for r in runs if r['head_sha']==commit),None)
        if match and match['status']=='completed':
            if match['conclusion']!='success':raise RuntimeError('Online build failed: '+match['html_url'])
            try:
                with urllib.request.urlopen(SITE+'version.json?verify='+commit,timeout=30) as response:live=json.load(response)
                if live.get('commit')==commit and live.get('state_id')==identity:return live
            except Exception:pass
        if attempt%3==0:write_status('deploying',state_id=identity,commit=commit)
        time.sleep(10)
    raise RuntimeError('Timed out waiting for the matching Pages deployment')

def save(message,preview=False,preview_name='alien-egg-incident',local_only=False,defer_external=False):
    if defer_external and (preview or local_only):raise ValueError('--defer-external is for approved public releases only; previews use --local-only')
    if local_only and not preview:raise ValueError('--local-only is available for preview branches only')
    if not re.fullmatch(r'[a-z0-9][a-z0-9-]*',preview_name):raise ValueError('Invalid preview folder name')
    branch=run(GIT+['branch','--show-current'])
    if not preview and branch!='main':raise RuntimeError('Feature branch: use --preview; public release requires main')
    if preview and branch=='main':raise RuntimeError('Preview saves require a separate feature branch')
    initial=source_id();write_status('validating',state_id=initial)
    env=os.environ.copy();env['APPDATA']=str(ROOT/'tools/userdata');env['LOCALAPPDATA']=str(ROOT/'tools/localdata')
    run(['python','tools/build_traffic_shaders.py'])
    run([GODOT,'--headless','--path','.', '--editor','--import','--quit'],env)
    if os.name=='nt':run(['powershell.exe','-NoProfile','-ExecutionPolicy','Bypass','-File','tools/launch_demo.ps1','-DispatchPrototype','-StartupCheck'],env)
    run([GODOT,'--headless','--path','.', '--script','tools/release_boot_check.gd'],env)
    run([GODOT,'--headless','--path','.', '--script','tools/frontage_audit.gd'],env)
    run([GODOT,'--headless','--path','.', '--script','scripts/gamepad_tests.gd'],env)
    run([GODOT,'--headless','--path','.', '--script','scripts/inventory_ledger_tests.gd'],env)
    run([GODOT,'--headless','--path','.', '--fixed-fps','60','--script','scripts/camera_obstruction_tests.gd','--','--camera-obstruction-test','--winding'],env)
    run([GODOT,'--headless','--path','.', '--fixed-fps','60','--script','scripts/gamepad_driving_tests.gd','--','--gamepad-driving-test','--winding'],env)
    for mode in ['--winding','--zen']:
        run([GODOT,'--headless','--path','.', '--fixed-fps','60','--script','scripts/dpad_mode_tests.gd','--','--dpad-mode-test',mode],env)
    run([GODOT,'--headless','--path','.', '--fixed-fps','60','--script','scripts/cargo_damage_tests.gd','--','--cargo-damage-test','--winding'],env)
    initial=source_id()
    run([GODOT,'--headless','--path','.', '--fixed-fps','60','--','--arcade-test'],env)
    run([GODOT,'--headless','--path','.', '--fixed-fps','60','--','--fleet-test'],env)
    run([GODOT,'--headless','--path','.', '--fixed-fps','60','--quit-after','1000','--','--package-test'],env)
    run([GODOT,'--headless','--path','.', '--fixed-fps','60','--quit-after','1000','--','--progression-test'],env)
    run([GODOT,'--headless','--path','.', '--fixed-fps','60','--quit-after','16000','--','--dispatch-test'],env)
    run([GODOT,'--headless','--path','.', '--fixed-fps','60','--quit-after','4000','--','--career-test'],env)
    run([GODOT,'--headless','--path','.', '--fixed-fps','60','--quit-after','18000','--','--seasonal-test','--winding'],env)
    run([GODOT,'--headless','--path','.', '--fixed-fps','60','--quit-after','18000','--','--recovery-test'],env)
    run([GODOT,'--headless','--path','.', '--fixed-fps','60','--quit-after','18000','--','--manifest-career-test'],env)
    run([GODOT,'--headless','--path','.', '--fixed-fps','60','--quit-after','18000','--','--manifest-career-test','--cooperate'],env)
    run([GODOT,'--headless','--path','.', '--fixed-fps','60','--quit-after','18000','--','--manifest-career-test','--defiant'],env)
    if 'WINTER PASS' not in run([GODOT,'--headless','--path','.', '--fixed-fps','60','--quit-after','2000','--','--winter-test'],env):
        raise RuntimeError('Winter recovery did not reach the depot')
    run([GODOT,'--headless','--path','.', '--fixed-fps','60','--quit-after','2000','--','--boss-test'],env)
    run([GODOT,'--headless','--path','.', '--fixed-fps','60','--quit-after','26000','--','--winding-test'],env)
    run([GODOT,'--headless','--path','.', '--fixed-fps','60','--','--incident-test'],env)
    run([GODOT,'--headless','--path','.', '--fixed-fps','60','--','--incident','--arcade-switch-test'],env)
    run([GODOT,'--headless','--path','.', '--fixed-fps','60','--','--curb-return-test'],env)
    run([GODOT,'--headless','--path','.', '--fixed-fps','60','--','--city-curb-return-test'],env)
    run([GODOT,'--headless','--path','.', '--fixed-fps','60','--','--scenery-test'],env)
    run([GODOT,'--headless','--path','.', '--fixed-fps','60','--','--feedback-test'],env)
    run([GODOT,'--headless','--path','.', '--fixed-fps','60','--','--arcade-switch-test'],env)
    run([GODOT,'--headless','--path','.', '--fixed-fps','60','--','--zen-test'],env)
    run([GODOT,'--headless','--path','.', '--fixed-fps','60','--','--outerbelt','--zen-test'],env)
    run([GODOT,'--headless','--path','.', '--fixed-fps','60','--','--outerbelt','--zen','--zen-roads-test'],env)
    run([GODOT,'--headless','--path','.', '--fixed-fps','60','--','--delivery-test'],env)
    run([GODOT,'--headless','--path','.', '--fixed-fps','60','--','--stunt-test'],env)
    run([GODOT,'--headless','--path','.', '--fixed-fps','60','--','--terrain-test'],env)
    run([GODOT,'--headless','--path','.', '--fixed-fps','60','--','--outerbelt','--terrain-test'],env)
    run([GODOT,'--headless','--path','.', '--fixed-fps','60','--','--outerbelt','--delivery-test'],env)
    run([GODOT,'--headless','--path','.', '--fixed-fps','60','--','--location-switch-test'],env)
    run([GODOT,'--headless','--path','.', '--script','tools/export_licenses.gd'],env)
    if source_id()!=initial:raise RuntimeError('Source changed during validation; waiting for the next stable saved state')
    stamp={'state_id':initial,'saved_at':datetime.datetime.now(datetime.timezone.utc).isoformat()}
    path=ROOT/'data/build_version.json'
    if not path.exists() or json.loads(path.read_text()).get('state_id')!=initial:path.write_text(json.dumps(stamp,indent=2))
    run(GIT+['add','.gitignore','.github','AGENTS.md','assets','data','scenes','scripts','tools','web','export_presets.cfg','project.godot','README.md','docs','Launch Demo.cmd','Launch Zen Drive.cmd','Launch Independence.cmd','Launch Alien Incident Preview.cmd','Launch Package Prototype.cmd','Launch Progression Preview.cmd','Launch Dispatch Preview.cmd','Launch Career Preview.cmd','Open Editor.cmd'])
    if run(GIT+['diff','--cached','--name-only']):run(GIT+['commit','-m',message])
    commit=run(GIT+['rev-parse','HEAD'])
    write_status('exporting',state_id=initial,commit=commit)
    (ROOT/'build/web').mkdir(parents=True,exist_ok=True)
    run([GODOT,'--headless','--path','.', '--export-release','Web','build/web/index.html'],env)
    run(['python','tools/package_web.py'])
    if not local_only and not defer_external:run(['python','tools/sync_external.py']+(['--preview','--preview-name',preview_name] if preview else []))
    if source_id()!=initial:raise RuntimeError('Source changed before upload; waiting for next saved state')
    if preview:
        run(GIT+['-c','credential.helper=','-c','credential.helper='+HELPER,'push','-u','origin',branch])
        write_status('preview_saved' if local_only else 'preview_mirrored',state_id=initial,commit=commit,branch=branch,external=None if local_only else 'D:/FedUp Driver/previews/'+preview_name,external_sync_pending=local_only,public_demo_unchanged=True)
        return initial
    run(GIT+['-c','credential.helper=','-c','credential.helper='+HELPER,'push','-u','origin','main'])
    write_status('deploying',state_id=initial,commit=commit)
    live=verify_deployment(commit,initial)
    write_status('published_external_pending' if defer_external else 'mirrored',state_id=initial,commit=commit,online=SITE,external=None if defer_external else 'D:/FedUp Driver',external_sync_pending=defer_external,live_version=live)
    return initial

if __name__=='__main__':
    parser=argparse.ArgumentParser();parser.add_argument('--local-only',action='store_true');parser.add_argument('--defer-external',action='store_true');parser.add_argument('--watch',action='store_true');parser.add_argument('--preview',action='store_true');parser.add_argument('--preview-name',default='alien-egg-incident');parser.add_argument('--message',default='Save verified FedUp Driver project state');args=parser.parse_args()
    if args.defer_external and (args.preview or args.watch or args.local_only):parser.error('--defer-external requires a one-shot public release')
    if args.preview and args.watch:parser.error('Preview saves are one-shot; omit --watch')
    if args.local_only and not args.preview:parser.error('--local-only requires --preview')
    if args.preview:STATUS=ROOT/'docs/preview-state-status.json'
    if not args.watch:
        try:save(args.message,args.preview,args.preview_name,args.local_only,args.defer_external)
        except Exception as error:write_status('error',error=str(error));raise
    else:
        last=source_id();saved=json.loads((ROOT/'data/build_version.json').read_text()).get('state_id') if (ROOT/'data/build_version.json').exists() else None
        changed_at=time.monotonic()
        while True:
            try:
                if run(GIT+['branch','--show-current'])!='main':time.sleep(3);continue
                current=source_id()
                if current!=last:last=current;changed_at=time.monotonic()
                if current!=saved and time.monotonic()-changed_at>=20:
                    saved=save('Mirror saved state '+current)
                    last=source_id();changed_at=time.monotonic()
            except Exception as error:write_status('error',error=str(error));changed_at=time.monotonic()
            time.sleep(3)
