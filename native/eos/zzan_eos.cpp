// Compile conditionally against the official Epic Online Services C SDK.
// No SDK headers, credentials, or redistributable binaries are committed.
#include <cstring>
#include <string>
#include <deque>
#include <future>
#include <thread>
#include <mutex>
#include <condition_variable>
#include <functional>
#include <type_traits>
#if defined(_WIN32)
#define ZZ_API extern "C" __declspec(dllexport)
#else
#define ZZ_API extern "C" __attribute__((visibility("default"),used))
#endif

#if __has_include("eos_sdk.h") && __has_include("eos_connect.h") && __has_include("eos_p2p.h")
#include "eos_sdk.h"
#include "eos_connect.h"
#include "eos_p2p.h"
namespace {
EOS_HPlatform platform=nullptr;
EOS_HConnect connectHandle=nullptr;
EOS_HP2P p2p=nullptr;
EOS_ProductUserId uid=nullptr;
EOS_NotificationId requestId=EOS_INVALID_NOTIFICATIONID,closedId=EOS_INVALID_NOTIFICATIONID,authId=EOS_INVALID_NOTIFICATIONID;
EOS_P2P_SocketId socketId{};
std::string displayName,returned;
std::deque<std::string> events;
bool initialized=false;
void event(std::string value){if(events.size()<256)events.push_back(std::move(value));}
std::string userString(EOS_ProductUserId user){
  char b[EOS_PRODUCTUSERID_MAX_LENGTH+1]={};
  int32_t length=sizeof(b);
  return user&&EOS_ProductUserId_ToString(user,b,&length)==EOS_Success?std::string(b):std::string();
}
void fail(const char* reason){event(std::string("error\n")+reason);}
void loginDevice();
void loggedIn(EOS_ProductUserId user){
  if(uid==user&&p2p)return;
  if(!platform||!user){fail("login_failed");return;}
  uid=user;p2p=EOS_Platform_GetP2PInterface(platform);
  if(!p2p){fail("p2p_unavailable");return;}
  socketId.ApiVersion=EOS_P2P_SOCKETID_API_LATEST;
  std::strncpy(socketId.SocketName,"ZZANPartyV1",sizeof(socketId.SocketName)-1);
  EOS_P2P_SetRelayControlOptions relay{};
  relay.ApiVersion=EOS_P2P_SETRELAYCONTROL_API_LATEST;
  relay.RelayControl=EOS_RC_AllowRelays;
  if(EOS_P2P_SetRelayControl(p2p,&relay)!=EOS_Success){fail("relay_unavailable");return;}
  EOS_P2P_AddNotifyPeerConnectionRequestOptions request{};
  request.ApiVersion=EOS_P2P_ADDNOTIFYPEERCONNECTIONREQUEST_API_LATEST;
  request.LocalUserId=uid;request.SocketId=&socketId;
  requestId=EOS_P2P_AddNotifyPeerConnectionRequest(p2p,&request,nullptr,[](const EOS_P2P_OnIncomingConnectionRequestInfo* info){
    if(!p2p||!uid)return;
    EOS_P2P_AcceptConnectionOptions accept{};
    accept.ApiVersion=EOS_P2P_ACCEPTCONNECTION_API_LATEST;
    accept.LocalUserId=uid;accept.RemoteUserId=info->RemoteUserId;accept.SocketId=&socketId;
    EOS_P2P_AcceptConnection(p2p,&accept);
  });
  EOS_P2P_AddNotifyPeerConnectionClosedOptions closed{};
  closed.ApiVersion=EOS_P2P_ADDNOTIFYPEERCONNECTIONCLOSED_API_LATEST;
  closed.LocalUserId=uid;closed.SocketId=&socketId;
  closedId=EOS_P2P_AddNotifyPeerConnectionClosed(p2p,&closed,nullptr,[](const EOS_P2P_OnRemoteConnectionClosedInfo* info){
    event("disconnected\n"+userString(info->RemoteUserId));
  });
  if(requestId==EOS_INVALID_NOTIFICATIONID||closedId==EOS_INVALID_NOTIFICATIONID){fail("notifications_unavailable");return;}
  EOS_Connect_AddNotifyAuthExpirationOptions auth{};
  auth.ApiVersion=EOS_CONNECT_ADDNOTIFYAUTHEXPIRATION_API_LATEST;
  authId=EOS_Connect_AddNotifyAuthExpiration(connectHandle,&auth,nullptr,[](const EOS_Connect_AuthExpirationCallbackInfo*){loginDevice();});
  event("login\n"+userString(uid));
}
void loginDevice(){
  EOS_Connect_Credentials credentials{};
  credentials.ApiVersion=EOS_CONNECT_CREDENTIALS_API_LATEST;
  credentials.Type=EOS_ECT_DEVICEID_ACCESS_TOKEN;
  EOS_Connect_UserLoginInfo user{};
  user.ApiVersion=EOS_CONNECT_USERLOGININFO_API_LATEST;user.DisplayName=displayName.c_str();
  EOS_Connect_LoginOptions options{};
  options.ApiVersion=EOS_CONNECT_LOGIN_API_LATEST;options.Credentials=&credentials;options.UserLoginInfo=&user;
  EOS_Connect_Login(connectHandle,&options,nullptr,[](const EOS_Connect_LoginCallbackInfo* result){
    if(result->ResultCode==EOS_Success){loggedIn(result->LocalUserId);return;}
    if(result->ResultCode!=EOS_InvalidUser){fail("login_failed");return;}
    EOS_Connect_CreateUserOptions create{};
    create.ApiVersion=EOS_CONNECT_CREATEUSER_API_LATEST;create.ContinuanceToken=result->ContinuanceToken;
    EOS_Connect_CreateUser(connectHandle,&create,nullptr,[](const EOS_Connect_CreateUserCallbackInfo* info){
      if(info->ResultCode==EOS_Success)loggedIn(info->LocalUserId);else fail("create_user_failed");
    });
  });
}
}
ZZ_API int zz_eos_available(){return 1;}
static void impl_close(){
  if(p2p){
    if(requestId!=EOS_INVALID_NOTIFICATIONID)EOS_P2P_RemoveNotifyPeerConnectionRequest(p2p,requestId);
    if(closedId!=EOS_INVALID_NOTIFICATIONID)EOS_P2P_RemoveNotifyPeerConnectionClosed(p2p,closedId);
  }
  if(connectHandle&&authId!=EOS_INVALID_NOTIFICATIONID)EOS_Connect_RemoveNotifyAuthExpiration(connectHandle,authId);
  requestId=closedId=authId=EOS_INVALID_NOTIFICATIONID;
  if(platform)EOS_Platform_Release(platform);
  platform=nullptr;connectHandle=nullptr;p2p=nullptr;uid=nullptr;events.clear();returned.clear();
}
static int impl_start(const char* product,const char* sandbox,const char* deployment,const char* client,const char* secret,const char* name){
  impl_close();
  if(!initialized){
    EOS_InitializeOptions options{};
    options.ApiVersion=EOS_INITIALIZE_API_LATEST;options.ProductName="ZZAN";options.ProductVersion="1.4.0";
    const auto r=EOS_Initialize(&options);
    if(r!=EOS_Success && r!=EOS_AlreadyConfigured)return 0;
    initialized=true;
  }
  EOS_Platform_Options options{};
  options.ApiVersion=EOS_PLATFORM_OPTIONS_API_LATEST;
  options.ProductId=product;options.SandboxId=sandbox;options.DeploymentId=deployment;
  options.ClientCredentials.ClientId=client;options.ClientCredentials.ClientSecret=secret;
  options.bIsServer=EOS_FALSE;
  options.Flags=EOS_PF_DISABLE_OVERLAY|EOS_PF_DISABLE_SOCIAL_OVERLAY;
  platform=EOS_Platform_Create(&options);
  if(!platform)return 0;
  connectHandle=EOS_Platform_GetConnectInterface(platform);
  if(!connectHandle){impl_close();return 0;}
  displayName=name;
  EOS_Connect_CreateDeviceIdOptions device{};
  device.ApiVersion=EOS_CONNECT_CREATEDEVICEID_API_LATEST;device.DeviceModel="ZZAN Mobile";
  EOS_Connect_CreateDeviceId(connectHandle,&device,nullptr,[](const EOS_Connect_CreateDeviceIdCallbackInfo* info){
    if(info->ResultCode==EOS_Success||info->ResultCode==EOS_DuplicateNotAllowed)loginDevice();
    else fail("device_id_failed");
  });
  return 1;
}
static void impl_tick(){
  if(!platform)return;
  EOS_Platform_Tick(platform);
  if(!p2p||!uid)return;
  for(int i=0;i<48;i++){
    char bytes[1170];uint32_t size=0;uint8_t channel=0,outChannel=0;
    EOS_ProductUserId peer=nullptr;
    EOS_P2P_SocketId incoming{};incoming.ApiVersion=EOS_P2P_SOCKETID_API_LATEST;
    EOS_P2P_ReceivePacketOptions options{};
    options.ApiVersion=EOS_P2P_RECEIVEPACKET_API_LATEST;options.LocalUserId=uid;options.MaxDataSizeBytes=sizeof(bytes);options.RequestedChannel=&channel;
    if(EOS_P2P_ReceivePacket(p2p,&options,&peer,&incoming,&outChannel,bytes,&size)!=EOS_Success)break;
    if(size<=sizeof(bytes)&&std::strcmp(socketId.SocketName,incoming.SocketName)==0)event("packet\n"+userString(peer)+"\n"+std::string(bytes,size));
  }
}
static const char* impl_poll(){
  if(events.empty())return nullptr;
  returned=std::move(events.front());events.pop_front();return returned.c_str();
}
static int impl_send(const char* peer,const char* text){
  if(!p2p||!uid||!peer||!text||std::strlen(text)>1000)return 0;
  auto remote=EOS_ProductUserId_FromString(peer);
  if(!EOS_ProductUserId_IsValid(remote))return 0;
  EOS_P2P_SendPacketOptions o{};
  o.ApiVersion=EOS_P2P_SENDPACKET_API_LATEST;o.LocalUserId=uid;o.RemoteUserId=remote;
  o.SocketId=&socketId;o.Channel=0;o.Data=text;o.DataLengthBytes=static_cast<uint32_t>(std::strlen(text));
  o.bAllowDelayedDelivery=EOS_TRUE;o.Reliability=EOS_PR_ReliableOrdered;
  return EOS_P2P_SendPacket(p2p,&o)==EOS_Success?1:0;
}
static void impl_disconnect(const char* peer){
  if(!p2p||!uid)return;
  auto remote=EOS_ProductUserId_FromString(peer);
  if(!EOS_ProductUserId_IsValid(remote))return;
  EOS_P2P_CloseConnectionOptions o{};
  o.ApiVersion=EOS_P2P_CLOSECONNECTION_API_LATEST;o.LocalUserId=uid;o.RemoteUserId=remote;o.SocketId=&socketId;
  EOS_P2P_CloseConnection(p2p,&o);
}

// The SDK requires all C API calls on one thread; Dart isolate scheduling
// cannot guarantee OS thread affinity. Dispatch through a dedicated worker.
namespace {
class Worker {
  std::mutex mutex;
  std::condition_variable cv;
  std::deque<std::function<void()>> queue;
  bool stopping=false;
  std::thread thread;
 public:
  Worker():thread([this]{
    for(;;){
      std::function<void()> task;
      {
        std::unique_lock<std::mutex> lock(mutex);
        cv.wait(lock,[this]{return stopping||!queue.empty();});
        if(stopping&&queue.empty())break;
        task=std::move(queue.front());queue.pop_front();
      }
      task();
    }
    impl_close();if(initialized)EOS_Shutdown();
  }){}
  ~Worker(){{std::lock_guard<std::mutex> lock(mutex);stopping=true;}cv.notify_one();thread.join();}
  template<class F> auto call(F f)->decltype(f()){
    auto task=std::make_shared<std::packaged_task<decltype(f())()>>(std::move(f));
    auto future=task->get_future();
    {std::lock_guard<std::mutex> lock(mutex);queue.emplace_back([task]{(*task)();});}
    cv.notify_one();return future.get();
  }
};
Worker& worker(){static Worker w;return w;}
}
ZZ_API int zz_eos_start(const char* p,const char* s,const char* d,const char* c,const char* k,const char* n){return worker().call([=]{return impl_start(p,s,d,c,k,n);});}
ZZ_API void zz_eos_tick(){worker().call([]{impl_tick();});}
ZZ_API const char* zz_eos_poll(){return worker().call([]{return impl_poll();});}
ZZ_API int zz_eos_send(const char* p,const char* t){return worker().call([=]{return impl_send(p,t);});}
ZZ_API void zz_eos_disconnect(const char* p){worker().call([=]{impl_disconnect(p);});}
ZZ_API void zz_eos_close(){worker().call([]{impl_close();});}
ZZ_API void zz_eos_foreground(int active){worker().call([=]{if(platform)EOS_Platform_SetApplicationStatus(platform,active?EOS_AS_Foreground:EOS_AS_BackgroundSuspended);});}
#else
ZZ_API int zz_eos_available(){return 0;}
ZZ_API int zz_eos_start(const char*,const char*,const char*,const char*,const char*,const char*){return 0;}
ZZ_API void zz_eos_tick(){}
ZZ_API const char* zz_eos_poll(){return nullptr;}
ZZ_API int zz_eos_send(const char*,const char*){return 0;}
ZZ_API void zz_eos_disconnect(const char*){}
ZZ_API void zz_eos_close(){}
ZZ_API void zz_eos_foreground(int){}
#endif
