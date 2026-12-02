package engine.sound
{
   import engine.MEngine;
   import engine.MStage;
   import engine.system.stepTo;
   import flash.events.Event;
   import flash.media.Sound;
   import flash.media.SoundChannel;
   import flash.media.SoundTransform;
   
   public class Music
   {
      
      private static var sceneMusVol:Number;
      
      private static var currentMusic:Music;
      
      private static var onFrameStep:Number = 0.4;
      
      private static var onFramePhase:Number = 0;
      
      public static var musics:Array = [];
      
      public static var musics_inprocess:Array = [];
      
      public var position:Number = 0;
      
      public var positionInLoop:Boolean = false;
      
      public var positionInFinish:Boolean = false;
      
      private var transform:SoundTransform = new SoundTransform();
      
      private var chan:SoundChannel = null;
      
      private var imusick:Sound;
      
      private var music:Sound;
      
      private var introId:int;
      
      private var loopId:int;
      
      public var id:String;
      
      private var targetVol:Number = 0;
      
      public var isModalMode:Boolean;
      
      public var playing:Boolean = false;
      
      public var stoper:Boolean = false;
      
      public function Music(param1:String, param2:int, param3:int)
      {
         super();
         imusick = Sounder.getSound(param2);
         music = Sounder.getSound(param3);
         loopId = param3;
         introId = param2;
         this.id = param1;
      }
      
      public static function setSceneMusVol(param1:Number) : void
      {
         sceneMusVol = param1;
         volSettingsChanged();
      }
      
      public static function playMusic(param1:int, param2:int) : void
      {
         var _loc3_:String = param1.toString() + "|" + param2.toString();
         if(!musics[_loc3_])
         {
            musics[_loc3_] = new Music(_loc3_,param1,param2);
         }
         (musics[_loc3_] as Music).playMe();
      }
      
      public static function resetPosition(param1:int, param2:int) : void
      {
         var _loc3_:String = param1.toString() + "|" + param2.toString();
         if(musics[_loc3_])
         {
            (musics[_loc3_] as Music).resetPosition_();
         }
      }
      
      public static function getWaveLevel() : Number
      {
         if(currentMusic && currentMusic.playing)
         {
            return currentMusic.chan.leftPeak + currentMusic.chan.rightPeak;
         }
         return 0;
      }
      
      internal static function onFrame() : void
      {
         onFramePhase += onFrameStep;
         if(onFramePhase > 1)
         {
            onFramePhase -= 1;
            for each(var _loc1_:Music in musics_inprocess)
            {
               _loc1_.onFrame_();
            }
         }
      }
      
      public static function stop() : void
      {
         if(currentMusic)
         {
            currentMusic.stoper = true;
            if(currentMusic.transform.volume != 0 && !currentMusic.positionInFinish)
            {
               currentMusic.startFrames();
            }
            else
            {
               currentMusic.releaseChan();
            }
         }
         currentMusic = null;
      }
      
      public static function deactivate() : void
      {
         if(currentMusic)
         {
            MEngine.debugOut("pos: " + currentPos().toFixed(1));
            currentMusic.position = currentPos();
            currentMusic.releaseChan();
         }
      }
      
      public static function activate() : void
      {
         if(currentMusic)
         {
            if(!currentMusic.positionInFinish)
            {
               currentMusic.playMe();
            }
         }
      }
      
      public static function volSettingsChanged() : void
      {
         if(currentMusic)
         {
            if(SoundVols.musON)
            {
               if(currentMusic.playing)
               {
                  currentMusic.targetVol = sceneMusVol * SoundVols.musVol;
                  currentMusic.startFrames();
               }
               else
               {
                  currentMusic.playMe();
               }
            }
            else if(currentMusic.playing)
            {
               currentMusic.startFrames();
            }
         }
         else if(MStage.currentScene)
         {
            playMusic(MStage.currentScene.music_intro,MStage.currentScene.music_loop);
         }
      }
      
      public static function currentPos() : Number
      {
         if(currentMusic)
         {
            if(currentMusic.chan)
            {
               return currentMusic.chan.position;
            }
         }
         return 0;
      }
      
      public static function getCurMusickId() : int
      {
         if(currentMusic)
         {
            if(currentMusic.positionInLoop)
            {
               return currentMusic.loopId;
            }
            return currentMusic.introId;
         }
         return MStage.currentScene.music_loop;
      }
      
      internal function resetPosition_() : void
      {
         if(!playing)
         {
            position = 0;
            positionInLoop = false;
            positionInFinish = false;
            transform.volume = SoundVols.musVol;
         }
      }
      
      private function playMe() : void
      {
         try
         {
            if(currentMusic != this)
            {
               stop();
            }
            stoper = false;
            if(!SoundVols.musON)
            {
               return;
            }
            targetVol = SoundVols.musVol * sceneMusVol;
            if(imusick || currentMusic === this)
            {
               transform.volume = targetVol;
            }
            else
            {
               transform.volume = 0.01;
            }
            currentMusic = this;
            if(!playing)
            {
               releaseChan();
               if(positionInLoop || !imusick)
               {
                  positionInLoop = true;
                  chan = music.play(position,1,transform);
                  MEngine.debugOut("MUS_LEN:" + music.length);
               }
               else
               {
                  positionInLoop = false;
                  chan = imusick.play(position,1,transform);
                  MEngine.debugOut("MUS_LEN:" + imusick.length);
               }
               if(!chan)
               {
                  return;
               }
               chan.addEventListener("soundComplete",onEnd);
               playing = true;
            }
            startFrames();
         }
         catch(e:Error)
         {
         }
      }
      
      private function startFrames() : void
      {
         if(musics_inprocess.indexOf(this) < 0)
         {
            musics_inprocess.push(this);
         }
      }
      
      private function stopFrames() : void
      {
         var _loc1_:int = musics_inprocess.indexOf(this);
         if(_loc1_ >= 0)
         {
            musics_inprocess.splice(_loc1_,1);
         }
      }
      
      private function releaseChan() : void
      {
         if(chan)
         {
            chan.removeEventListener("soundComplete",onEnd);
            chan.stop();
            chan = null;
         }
         playing = false;
      }
      
      private function onEnd(param1:Event) : void
      {
         try
         {
            position = 0;
            playing = false;
            if(!stoper)
            {
               if(!music)
               {
                  stopFrames();
                  positionInLoop = false;
                  positionInFinish = true;
                  releaseChan();
               }
               else
               {
                  positionInLoop = true;
                  playMe();
               }
            }
            else
            {
               positionInLoop = music != null;
               releaseChan();
            }
         }
         catch(e:Error)
         {
         }
      }
      
      private function onFrame_() : void
      {
         var _loc1_:Number = NaN;
         try
         {
            _loc1_ = 0;
            if(!stoper && MEngine.active && SoundVols.musON)
            {
               _loc1_ = targetVol;
            }
            if(MStage.modalDialog)
            {
               _loc1_ *= 0.33;
            }
            if(Math.abs(_loc1_ - transform.volume) < 0.06)
            {
               transform.volume = _loc1_;
               stopFrames();
               if(transform.volume < 0.03)
               {
                  if(chan)
                  {
                     position = chan.position;
                  }
                  releaseChan();
               }
            }
            else
            {
               transform.volume = stepTo(transform.volume,_loc1_,0.1);
            }
            if(chan)
            {
               chan.soundTransform = transform;
            }
         }
         catch(e:Error)
         {
         }
      }
   }
}

