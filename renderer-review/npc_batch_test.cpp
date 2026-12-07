#include "pq_npc_batch.h"
#include <cassert>
using namespace pq::coexist;
int main(){
 constexpr uint32_t id=17760439,z=240;
 std::array<uint8_t,kWireSize> b{};
 auto put=[&](unsigned i,uint32_t n){for(unsigned j=0;j<4;++j)b[i+j]=n>>(j*8);};
 auto now=NpcBatch::Clock::now();NpcBatch t;
 put(0,1);put(4,z);put(8,id);put(12,2);put(16,17760402);put(20,1);
 t.Update(b.data(),kWireSize,now);assert(t.Get(1,z,now)[0].color==Color(2));assert(t.Get(1,z,now)[1].id==17760402);
 assert(!t.Get(2,z,now)[0].id);assert(!t.Get(1,z,now+std::chrono::seconds(3))[0].id);
 put(16,id);t.Update(b.data(),kWireSize,now);assert(!t.Get(1,z,now)[0].id);
 put(16,17764591);t.Update(b.data(),kWireSize,now);assert(!t.Get(1,z,now)[0].id);
 put(16,0);put(20,0);put(12,5);t.Update(b.data(),kWireSize,now);assert(!t.Get(1,z,now)[0].id);
 put(12,2);t.Update(b.data(),16,now);assert(!t.Get(1,z,now)[0].id);
 assert(Color(3)!=Color(4)&&Color(1)!=Color(2));
}
