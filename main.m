// Shows total system power (SMC key PSTR) in the menu bar.
#import <Cocoa/Cocoa.h>
#import <IOKit/IOKitLib.h>
#import <ServiceManagement/ServiceManagement.h>

typedef struct { uint16_t version, length; uint32_t cpu, gpu, mem; } PLimit;
typedef struct { uint32_t size, type; uint8_t attr; } KeyInfo;
typedef struct {
  uint32_t key;
  struct { uint8_t major, minor, build, reserved; uint16_t release; } vers;
  PLimit pLimit; KeyInfo info;
  uint8_t result, status, data8; uint32_t data32; uint8_t bytes[32];
} SMCData;

static io_connect_t conn;

static BOOL call(SMCData *in, SMCData *out) {
  size_t size = sizeof *out;
  return IOConnectCallStructMethod(conn, 2, in, sizeof *in, out, &size) == KERN_SUCCESS && out->result == 0;
}

// Returns watts, or -1 if the sensor can't be read.
static float readWatts(void) {
  SMCData in = {0}, out = {0};
  in.key = 'PSTR';
  in.data8 = 9;  // key info
  if (!call(&in, &out) || out.info.type != 'flt ' || out.info.size != 4) return -1;
  in.info.size = out.info.size;
  in.data8 = 5;  // read value
  if (!call(&in, &out)) return -1;
  float w; memcpy(&w, out.bytes, 4);
  return w;
}

@interface App : NSObject <NSApplicationDelegate, NSMenuDelegate>
@end
@implementation App {
  NSStatusItem *_item; NSMenuItem *_avg, *_peak, *_login;
  double _sum, _max; long _n; float _recent[3];
}
- (void)applicationDidFinishLaunching:(NSNotification *)n {
  io_service_t s = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSMC"));
  if (s) { IOServiceOpen(s, mach_task_self(), 0, &conn); IOObjectRelease(s); }
  _item = [NSStatusBar.systemStatusBar statusItemWithLength:NSVariableStatusItemLength];
  _item.button.font = [NSFont monospacedDigitSystemFontOfSize:NSFont.systemFontSize weight:NSFontWeightRegular];
  _item.button.toolTip = @"Total system power";
  NSMenu *m = [NSMenu new]; m.delegate = self;
  _avg = [m addItemWithTitle:@"" action:nil keyEquivalent:@""];
  _peak = [m addItemWithTitle:@"" action:nil keyEquivalent:@""];
  [m addItem:NSMenuItem.separatorItem];
  _login = [m addItemWithTitle:@"Open at Login" action:@selector(toggleLogin) keyEquivalent:@""];
  _login.target = self;
  [m addItemWithTitle:@"Quit Watts" action:@selector(terminate:) keyEquivalent:@"q"];
  _item.menu = m;
  [self tick];
  NSTimer *t = [NSTimer timerWithTimeInterval:2 target:self selector:@selector(tick) userInfo:nil repeats:YES];
  t.tolerance = 0.3;
  [NSRunLoop.mainRunLoop addTimer:t forMode:NSRunLoopCommonModes];
}
- (void)tick {
  float w = readWatts();
  if (w < 0) { _item.button.title = @"– W"; return; }
  _recent[_n % 3] = w; _n++; _sum += w; _max = MAX(_max, w);
  int k = (int)MIN(_n, 3); float r = 0;
  for (int i = 0; i < k; i++) r += _recent[i];
  _item.button.title = [NSString stringWithFormat:@"%.0f W", r / k];
  _avg.title = [NSString stringWithFormat:@"Average since launch: %.0f W", _sum / _n];
  _peak.title = [NSString stringWithFormat:@"Peak: %.0f W", _max];
}
- (void)menuNeedsUpdate:(NSMenu *)m {
  _login.state = SMAppService.mainAppService.status == SMAppServiceStatusEnabled;
}
- (void)toggleLogin {
  SMAppService *s = SMAppService.mainAppService; NSError *e = nil;
  BOOL ok = s.status == SMAppServiceStatusEnabled ? [s unregisterAndReturnError:&e] : [s registerAndReturnError:&e];
  if (!ok && e) [[NSAlert alertWithError:e] runModal];
}
@end

int main(int argc, char **argv) {
  @autoreleasepool {
    App *d = [App new];
    NSApplication.sharedApplication.delegate = d;
    [NSApp setActivationPolicy:NSApplicationActivationPolicyAccessory];
    [NSApp run];
  }
}
