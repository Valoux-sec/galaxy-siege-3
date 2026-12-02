package engine.ads
{
   import com.milkmangames.nativeextensions.*;
   import engine.MEngine;
   import engine.achievements.SubmitDialogue;
   import engine.system.Base64;
   import engine.system.Settings;
   import flash.events.Event;
   import flash.net.URLLoader;
   import flash.net.URLRequest;
   
   public class HiscoreManager
   {
      
      private static var inited:Boolean = false;
      
      private static var onWebScoreGetted:Function;
      
      private static var loggedIn:Boolean = false;
      
      private static var submitOnLogin:Boolean;
      
      private static var scoresToSubmit:int;
      
      private static var leaderboardID1:String;
      
      private static var leaderboardID2:String;
      
      private static var showLeadeboardOnLogin:Boolean;
      
      public static var showAfterSubmit:Boolean = true;
      
      public function HiscoreManager()
      {
         super();
      }
      
      public static function init() : void
      {
         if(inited)
         {
            return;
         }
         inited = true;
         try
         {
            if(!GoogleGames.isSupported())
            {
               MEngine.debugOut("GoogleGames is not supported on this platform (not android!)");
               return;
            }
            GoogleGames.create();
            GoogleGames.games.addEventListener("SUBMIT_SCORE_SUCCEEDED",onScoreSubmitted);
            GoogleGames.games.addEventListener("SIGN_IN_SUCCEEDED",onSignedIn);
            MEngine.debugOut("GoogleGames Loaded version: 2.10.0");
         }
         catch(e:Error)
         {
            MEngine.debugOut("Exceprion: " + e.getStackTrace());
         }
      }
      
      public static function _submitWebScore(param1:String, param2:String, param3:Function) : void
      {
         var _loc6_:String = null;
         var _loc8_:int = 0;
         var _loc10_:int = 0;
         var _loc12_:int = 0;
         var _loc9_:int = 0;
         var _loc4_:String = null;
         var _loc11_:int = 0;
         var _loc5_:URLRequest = null;
         var _loc7_:URLLoader = null;
         onWebScoreGetted = param3;
         try
         {
            _loc6_ = "␞l␞" + param1 + "␞name␞" + param2 + "␞score␞" + Settings.gameID + "␞gameID";
            _loc8_ = _loc6_.length;
            _loc6_ = "" + _loc8_ + _loc6_;
            MEngine.debugOut(_loc6_);
            _loc6_ = Base64.encode(_loc6_);
            _loc10_ = 2 + (_loc6_.length & 3);
            MEngine.debugOut(_loc6_);
            _loc12_ = _loc6_.length;
            _loc9_ = _loc12_ % (_loc10_ * 2);
            _loc4_ = "";
            _loc11_ = _loc12_ - 1;
            while(_loc11_ >= _loc12_ - _loc9_)
            {
               _loc4_ += _loc6_.charAt(_loc11_);
               _loc11_--;
            }
            _loc6_ = _loc6_.substr(0,_loc12_ - _loc9_);
            while(_loc6_.length > 0)
            {
               _loc4_ += _loc6_.substr(_loc10_,_loc10_) + _loc6_.substr(0,_loc10_);
               _loc6_ = _loc6_.substr(_loc10_ * 2);
            }
            _loc6_ = _loc4_;
            MEngine.debugOut(_loc6_);
            _loc6_ = "http://flashgametime.org/hiscores/?r=" + _loc6_;
            _loc5_ = new URLRequest(_loc6_);
            _loc7_ = new URLLoader();
            _loc7_.addEventListener("complete",onAnswer);
            _loc7_.load(_loc5_);
         }
         catch(e:Error)
         {
            onWebScoreGetted(null);
         }
      }
      
      private static function onAnswer(param1:Event) : void
      {
         var _loc2_:Array = null;
         var _loc5_:String = null;
         var _loc3_:Array = null;
         var _loc4_:Array = null;
         var _loc7_:Object = null;
         var _loc8_:Array = null;
         MEngine.debugOut(param1.target.data);
         if(param1.target.data != "error")
         {
            _loc2_ = [];
            _loc5_ = null;
            _loc3_ = (param1.target.data as String).split("␞-␞-␞");
            param1.target.removeEventListener("complete",onAnswer);
            for each(var _loc6_:String in _loc3_)
            {
               _loc4_ = _loc6_.split("␞");
               if(_loc4_[0] === "yourID")
               {
                  _loc5_ = _loc4_[1];
               }
               else if(_loc4_.length > 2)
               {
                  _loc7_ = {};
                  _loc2_.push(_loc7_);
                  _loc7_.yourID = _loc5_;
                  _loc8_ = [];
                  _loc7_.scores = _loc8_;
                  while(_loc4_.length > 2)
                  {
                     _loc8_.push({
                        "id":_loc4_.shift(),
                        "name":_loc4_.shift(),
                        "score":parseFloat(_loc4_.shift())
                     });
                  }
                  _loc5_ = null;
               }
            }
         }
         onWebScoreGetted(_loc2_);
      }
      
      public static function submitScores(param1:String, param2:int, param3:String = "") : void
      {
         leaderboardID1 = param1;
         leaderboardID2 = param3;
         try
         {
            if(!checkSignedIn())
            {
               submitOnLogin = true;
               scoresToSubmit = param2;
               leaderboardID1 = param1;
               leaderboardID2 = param3;
               login();
               return;
            }
            MEngine.debugOut("Submitting score of " + param2);
            GoogleGames.games.submitScore(param1,param2);
         }
         catch(e:Error)
         {
            MEngine.debugOut("Exceprion: " + e.getStackTrace());
         }
      }
      
      public static function unlockAchievement(param1:String, param2:String) : void
      {
         MEngine.debugOut("Achievement android unlock: " + param1);
         GoogleGames.games.unlockAchievement(param1);
      }
      
      public static function checkSignedIn() : Boolean
      {
         if(!inited)
         {
            return false;
         }
         return GoogleGames.games.isSignedIn();
      }
      
      private static function onAuthSucceeded(param1:*) : void
      {
         MEngine.debugOut("game center logged in.");
         loggedIn = true;
         reshowIfNeed();
      }
      
      private static function onAuthFailed(param1:*) : void
      {
         MEngine.debugOut("game center login failed.");
      }
      
      private static function login() : void
      {
         MEngine.debugOut("HIscoreManager: login() called");
         init();
         try
         {
            GoogleGames.games.signIn();
         }
         catch(e:Error)
         {
            MEngine.debugOut(e.getStackTrace());
         }
      }
      
      public static function showLeaderboard(param1:String = "", param2:String = "") : void
      {
         if(!checkSignedIn())
         {
            showLeadeboardOnLogin = true;
            leaderboardID1 = param1;
            leaderboardID2 = param2;
            login();
            return;
         }
         if(!param1)
         {
            throw new Error("not setup android leaderboard id");
         }
         MEngine.debugOut("Call leaderboard show");
         GoogleGames.games.showLeaderboard(param1);
         MEngine.debugOut("leaderBoard show called.");
      }
      
      private static function onSignedIn(param1:*) : void
      {
         MEngine.debugOut("Player signed in!");
         MEngine.debugOut(param1);
         reshowIfNeed();
      }
      
      private static function getCurrentName() : String
      {
         return GoogleGames.games.getCurrentPlayerName();
      }
      
      private static function reshowIfNeed() : void
      {
         SubmitDialogue.setPlayerName(getCurrentName());
         if(showLeadeboardOnLogin)
         {
            showLeadeboardOnLogin = false;
            showLeaderboard(leaderboardID1,leaderboardID2);
         }
         else if(submitOnLogin)
         {
            submitOnLogin = false;
            submitScores(leaderboardID1,scoresToSubmit,leaderboardID2);
         }
      }
      
      private static function onScoreSubmitted(param1:*) : void
      {
         if(showAfterSubmit)
         {
            showLeaderboard(leaderboardID1,leaderboardID2);
         }
         MEngine.debugOut("Score " + param1.score + " submitted to leaderboard " + param1.leaderboardId);
      }
      
      private static function onGamesError(param1:*) : void
      {
         MEngine.debugOut("ERROR: " + param1.type + ": " + param1.failureReason);
      }
      
      private static function onUnlocked(param1:*) : void
      {
         MEngine.debugOut("the achievement " + param1.achievementId + " was unlocked!");
      }
      
      private static function onUnlockFailed(param1:*) : void
      {
         MEngine.debugOut("something went wrong: " + param1.failureReason);
      }
   }
}

