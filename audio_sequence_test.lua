-- Explicit, session-only local diagnostic. Never sends messages or changes saved state.
local M={selected=1};local Tracks=require('audio_sequence_tracks');local Audio=require('invite_sound');local Player=require('invite_sound_player')
function M.clock()
 local ok,i=pcall(require,'imgui');if ok and type(i.GetTime)=='function'then return i.GetTime()end
end
local function clock()local ok,n=pcall(M.clock);if ok and type(n)=='number' and n==n and n>=0 and n<math.huge then return n end end
local function prepare(volume,track_id)
 local ok,chunks,msg=pcall(Player.prepare_sequence,volume,track_id)
 if not ok then return nil,'Could not prepare the local test recording.'end;return chunks,msg
end
local function play(chunk)
 local ok,result,msg=pcall(Player.play_sequence_chunk,chunk)
 if not ok then return false,'Could not play the local test segment.'end;return result==true,msg
end
function M.gate(c,ctx)
 return Audio.private_test_allowed(c,ctx or M.context)
end
function M.allowed(c)
 local a=Audio.ensure(c)
 return M.gate(c) and c.quest_shares and type(c.quest_shares.owner)=='string' and c.quest_shares.owner~='' and not a.muted[1] and a.volume[1]>0
end
local function owned(c)
 local a=Audio.active;return a and a.kind=='audio_sequence_test' and (not c or a.config==c) and a or nil
end
function M.stop(c)
 local a=owned(c)
 if a then a.stopping=true;local ok,msg=Audio.stop();if not ok then M.notice=msg;return false end end
 M.notice='Test stopped.';return true
end
function M.close(c)
 if not M.stop(c)then return false end
 M.open=nil;M.config=nil;M.context=nil;return true
end
function M.guard(c)
 local a=owned();if not a then return end
 if a.stopping then return end
 if a.config~=c or not M.open or M.config~=c or not c.quest_shares or a.owner~=c.quest_shares.owner or not M.allowed(c) or Audio.ensure(c).volume[1]~=a.volume then M.stop()end
end
function M.show(c,ctx)
 if not M.gate(c,ctx)then return false end
 M.context=ctx or M.context;M.open=true;M.config=c;M.notice='Choose a recording, then play one full pass.';return true
end
function M.start(c)
 if not M.open or M.config~=c or not M.allowed(c)then return false,'Local test is closed or muted.'end
 if not clock()then return false,'A monotonic playback clock is unavailable.'end
 -- Never preempt another notification; replay may stop only this test.
 Audio.guard(c)
 if Audio.active and not owned(c)then return false,'Another notification is playing. Try again after it finishes.'end
 if owned(c) and not M.stop(c)then return false,M.notice end
 local volume=Audio.ensure(c).volume[1]
 local track_id=M.selected;local track=Tracks[track_id];if not track then return false,'Choose a local test recording.'end
 local chunks,message=prepare(volume,track_id);if not chunks then return false,message end
 if not M.allowed(c) or Audio.ensure(c).volume[1]~=volume then return false,'Local test permission or volume changed.'end
 local now=clock();if not now then return false,'Playback clock became unavailable.'end
 local ok,reason=play(chunks[1]);if not ok then return false,'Segment 1 of '..#chunks..': '..(reason or 'Playback failed.') end
 Audio.active={kind='audio_sequence_test',config=c,owner=c.quest_shares.owner,id='local_sequence_test',sender='',volume=volume,chunks=chunks,index=1,started=now,deadline=now+chunks[1].duration,last=now,awaiting_frame=true}
 local after=clock();if not after or after<now then M.stop(c);return false,'Playback clock became unavailable.'end
 Audio.active.started=after;Audio.active.deadline=after+chunks[1].duration;Audio.active.last=after
 M.notice='Playing segment 1 of '..#chunks..'.';return true,M.notice
end
function M.tick(c)
 M.guard(c);local a=owned(c);if not a or a.stopping then return end
 local now=clock();if not now or now<a.last then M.stop(c);M.notice='Test stopped: playback clock changed.';return end
 -- ImGui time is fixed within a frame. Preparation and native playback may
 -- start well after that timestamp; anchor only on the next advancing frame
 -- so NOSTOP never sees an early boundary caused by that synchronous work.
 if a.awaiting_frame then
  if now==a.last then return end
  a.awaiting_frame=nil;a.started=now;a.deadline=now+a.chunks[a.index].duration;a.last=now;return
 end
 a.last=now;if now<a.deadline then return end
 if a.index==#a.chunks then
  if M.stop(c)then M.notice='Full pass complete. Replay to listen again.'end;return
 end
 -- No catch-up loop. A delayed frame never skips audio.
 local next_index=a.index+1
 local ok,message=play(a.chunks[next_index])
 if not ok then M.stop(c);M.notice='Segment '..next_index..' of '..#a.chunks..': '..(message or 'Audio was busy; test stopped.');return end
 local after=clock();if not after or after<now then M.stop(c);M.notice='Test stopped: playback clock changed.';return end
 now=after
 a.index=next_index;a.started=now;a.deadline=now+a.chunks[next_index].duration;a.last=now;a.awaiting_frame=true
 M.notice='Playing segment '..next_index..' of '..#a.chunks..'.'
end
function M.controls(i,ctx)
 if M.gate(ctx.config,ctx) and i.Button('Full recording playback test##audio_sequence')then M.show(ctx.config,ctx)end
end
function M.draw(i,ctx)
 if not M.open then return end
 if M.config~=ctx.config or not M.gate(ctx.config,ctx)then M.close();return end
 M.context=ctx
 M.tick(ctx.config)
 if not M.gate(ctx.config,ctx)then M.close();return end
 local open={true}
 if i.Begin('Local audio test###pq_audio_sequence',open)then
  local track=Tracks[M.selected] or Tracks[1]
  i.TextWrapped(track.title..' | '..string.format('%.3f',track.duration)..' seconds | One pass')
  for id,row in ipairs(Tracks)do
   if i.Button(row.title..'##audio_sequence_track_'..id) and M.gate(ctx.config,ctx)then
    if M.stop(ctx.config)then M.selected=id;M.notice='Selected '..row.title..'. Press Play to begin.'end
   end
   if id<#Tracks then i.SameLine()end
  end
  i.TextWrapped('Consecutive original segments. No repeated intro. Native audio handoffs and frame scheduling may produce a small gap or click; this test checks that on your client.')
  if i.Button(owned(ctx.config) and 'Replay from start##audio_sequence_play' or 'Play full test##audio_sequence_play')then local _,msg=M.start(ctx.config);M.notice=msg end
  i.SameLine();if i.Button('Stop##audio_sequence_stop')then M.stop(ctx.config)end
  if M.notice then i.TextWrapped(M.notice)end
  if i.Button('Close##audio_sequence_close')then open[1]=false end
 end
 i.End();if not open[1]then M.close(ctx.config)end
end
return M
