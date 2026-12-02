package engine.sound
{
   import engine.system.Settings;
   
   public class SoundVols
   {
      
      public static var fxVol:Number = 1;
      
      public static var fxON:Boolean = true;
      
      public static var musVol:Number = 0.75;
      
      public static var musON:Boolean = true;
      
      private static var prevSave1:Number = -20021;
      
      private static var prevSave2:Number = -20021;
      
      private static var prevSave3:int = -20021;
      
      private static var prevSave4:int = -20021;
      
      public function SoundVols()
      {
         super();
      }
      
      public static function loadSettings() : void
      {
         SoundVols.setFXVol(Settings.read("FXVOL",1),false);
         SoundVols.setMusicVol(Settings.read("MUSVOL",1),false);
         SoundVols.enableFX(Settings.read("FXENABLED",true),false);
         SoundVols.enableMusic(Settings.read("MUSENABLED",true),false);
      }
      
      public static function saveSettings() : void
      {
         if(prevSave1 != musVol)
         {
            Settings.write("MUSVOL",musVol);
            prevSave1 = musVol;
         }
         if(prevSave2 != fxVol)
         {
            Settings.write("FXVOL",fxVol);
            prevSave2 = fxVol;
         }
         if(prevSave3 === -20021 || Boolean(prevSave3) != musON)
         {
            Settings.write("MUSENABLED",musON);
            if(musON)
            {
               prevSave3 = 1;
            }
            else
            {
               prevSave3 = 0;
            }
         }
         if(prevSave4 === -20021 || Boolean(prevSave4) != fxON)
         {
            Settings.write("FXENABLED",fxON);
            if(fxON)
            {
               prevSave4 = 1;
            }
            else
            {
               prevSave4 = 0;
            }
         }
      }
      
      public static function setMusicVol(param1:Number, param2:Boolean = true) : void
      {
         musVol = param1;
         if(param2)
         {
            saveSettings();
         }
         Music.volSettingsChanged();
      }
      
      public static function setFXVol(param1:Number, param2:Boolean = true) : void
      {
         fxVol = param1;
         if(param2)
         {
            saveSettings();
         }
      }
      
      public static function enableMusic(param1:Boolean, param2:Boolean = true) : void
      {
         musON = param1;
         if(param2)
         {
            saveSettings();
         }
         Music.volSettingsChanged();
      }
      
      public static function enableFX(param1:Boolean, param2:Boolean = true) : void
      {
         fxON = param1;
         if(param2)
         {
            saveSettings();
         }
      }
   }
}

