package engine.achievements
{
   import engine.MButton;
   import engine.MDisplayObject;
   import engine.MEngine;
   import engine.MMovieClip;
   import engine.MStage;
   import engine.MTextField;
   import engine.ads.HiscoreManager;
   import engine.system.MLocale;
   import engine.system.Settings;
   import flash.events.KeyboardEvent;
   
   public class SubmitDialogue extends MMovieClip
   {
      
      public static var disableNameEdit:Boolean = false;
      
      public static var playerName:String;
      
      public static var overrideWebSubmitFunction:Function;
      
      private static var time:int;
      
      public var scoreTxt:MTextField;
      
      public var nameTxt:MTextField;
      
      public var caret:MDisplayObject;
      
      public var score:int;
      
      public var androidLeaderboardID:String;
      
      public var iOSLeaderboardID:String;
      
      public var submitBtn:MButton;
      
      public function SubmitDialogue()
      {
         super();
      }
      
      public static function setPlayerName(param1:String) : void
      {
         playerName = param1;
         Settings.writePermanent("playerName",playerName);
      }
      
      override public function constructor() : void
      {
         super.constructor();
         playerName = Settings.readPermanent("playerName","");
         onKey(null);
         MEngine.instance.stage.addEventListener("keyDown",onKey);
      }
      
      override public function destructor() : void
      {
         MEngine.instance.stage.removeEventListener("keyDown",onKey);
      }
      
      private function onKey(param1:KeyboardEvent) : void
      {
         if(!disableNameEdit)
         {
            if(param1)
            {
               trace(param1.keyCode);
               if(param1.keyCode === 8 || param1.keyCode === 37 || param1.keyCode === 46)
               {
                  playerName = playerName.substr(0,playerName.length - 1);
               }
               else if(param1.keyCode >= 32)
               {
                  playerName += String.fromCharCode(param1.keyCode);
                  playerName = playerName.substr(0,16);
               }
            }
            nameTxt.setText(playerName);
         }
      }
      
      public function submit() : void
      {
         HiscoreManager.submitScores(androidLeaderboardID,score,iOSLeaderboardID);
         MStage.closeCurrentScene();
      }
      
      override public function update() : void
      {
         submitBtn.enabled = true || !this.isPlaying && MLocale.trim(playerName).length > 1;
         if(submitBtn.enabled)
         {
            submitBtn.alpha = 1;
         }
         else
         {
            submitBtn.alpha = 0.6;
         }
         time = time + 1;
         if(!disableNameEdit)
         {
            caret.visible = false && (time & 0x10) != 0;
         }
         else
         {
            caret.visible = false;
         }
         caret.x = nameTxt.fieldWidth / 2;
      }
   }
}

