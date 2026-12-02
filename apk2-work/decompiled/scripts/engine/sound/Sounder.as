package engine.sound
{
   import engine.reest.GreestRecord;
   import engine.reest.Reests;
   import flash.media.Sound;
   import flash.media.SoundChannel;
   import flash.media.SoundTransform;
   
   public class Sounder
   {
      
      private static var inited:Boolean = false;
      
      public static var sounds:Vector.<Sound>;
      
      public static var sndTransform:SoundTransform;
      
      private static var curSndFrame:int = 0;
      
      private static var curSndFrameForward:int = 1;
      
      public static var lastSndChan:SoundChannel;
      
      public static var lastSound:Sound;
      
      private static var sndsFrames:Vector.<int> = new Vector.<int>(100,true);
      
      private static var chanels:Array = [];
      
      public function Sounder()
      {
         super();
      }
      
      public static function onFrame() : void
      {
         Music.onFrame();
         curSndFrame = curSndFrame + 1;
         curSndFrameForward = curSndFrameForward + 1;
      }
      
      public static function initAllSounds() : void
      {
         var _loc2_:int = 0;
         var _loc1_:GreestRecord = null;
         if(!inited)
         {
            sounds = new Vector.<Sound>(Reests.sreest.items.length,false);
            SoundVols.loadSettings();
            sndTransform = new SoundTransform();
            inited = true;
         }
         else
         {
            _loc2_ = 0;
            while(_loc2_ < Reests.sreest.items.length)
            {
               _loc1_ = Reests.sreest.items[_loc2_];
               if(_loc1_)
               {
                  sounds[_loc1_.id] = null;
               }
               _loc2_++;
            }
            Music.stop();
            Music.musics = [];
         }
      }
      
      public static function getSound(param1:int) : Sound
      {
         if(param1 >= sounds.length)
         {
            return null;
         }
         try
         {
            if(!sounds[param1])
            {
               sounds[param1] = new Reests.sreest.getItemByID(param1).c();
            }
            return sounds[param1];
         }
         catch(e:Error)
         {
         }
         return null;
      }
      
      public static function snd(param1:int, param2:Number = 1) : void
      {
         var _loc3_:Sound = null;
         if(param1 > 0)
         {
            if(inited)
            {
               if(SoundVols.fxVol > 0.01 && SoundVols.fxON && sndsFrames[param1] < curSndFrame)
               {
                  sndsFrames[param1] = curSndFrameForward;
                  if(chanels[param1])
                  {
                     (chanels[param1] as SoundChannel).stop();
                  }
                  sndTransform.volume = SoundVols.fxVol * param2;
                  _loc3_ = getSound(param1);
                  if(_loc3_)
                  {
                     chanels[param1] = _loc3_.play(0,1,sndTransform);
                  }
                  lastSound = _loc3_;
               }
            }
         }
      }
      
      public static function stop(param1:int) : void
      {
         if(inited)
         {
            if(SoundVols.fxVol > 0.01 && SoundVols.fxON && sndsFrames[param1] < curSndFrame)
            {
               if(chanels[param1])
               {
                  (chanels[param1] as SoundChannel).stop();
               }
            }
         }
      }
   }
}

