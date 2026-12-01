package engine.achievements
{
   import engine.Lib;
   import engine.MButton;
   import engine.MDisplayObjectContainer;
   import engine.MStage;
   import engine.sound.Sounder;
   
   public class Notify
   {
      
      private static var notifys:Array = [];
      
      private var onClick:Function;
      
      private var clip:MDisplayObjectContainer;
      
      private var btn:MButton;
      
      public function Notify()
      {
         super();
      }
      
      public static function notify(param1:int, param2:Function) : void
      {
         var _loc3_:Notify = new Notify();
         _loc3_.clip = Lib.loadObject("notify");
         _loc3_.btn = _loc3_.clip.getChildrenByName("btn") as MButton;
         _loc3_.btn.animation = param1;
         _loc3_.onClick = param2;
         while(busyY(_loc3_.clip.y))
         {
            _loc3_.clip.y += 70;
         }
         _loc3_.btn.callback = _loc3_.clickProcess;
         MStage.currentScene.addChild(_loc3_.clip);
         if(_loc3_.clip.x > 350)
         {
            TrophyRoom.spawnStar(_loc3_.clip.x - 100,_loc3_.clip.y,20);
         }
         else
         {
            TrophyRoom.spawnStar(_loc3_.clip.x + 100,_loc3_.clip.y,20);
         }
         §§push(Sounder);
         var _loc4_:TrophyRoom = TrophyRoom;
         if(!engine.achievements.TrophyRoom._instance)
         {
            engine.achievements.TrophyRoom._instance = engine.Lib.loadScene("trophyRoom") as engine.achievements.TrophyRoom;
         }
         §§pop().snd(engine.achievements.TrophyRoom._instance.showAnimationSound);
         notifys.push(_loc3_);
      }
      
      private static function busyY(param1:Number) : Boolean
      {
         if(param1 > 480 - 60)
         {
            return false;
         }
         for each(var _loc2_:Notify in notifys)
         {
            if(_loc2_.clip.y === param1)
            {
               return true;
            }
         }
         return false;
      }
      
      public static function hideByPic(param1:int) : void
      {
         for each(var _loc2_:Notify in notifys)
         {
            if(_loc2_.btn.animation === param1)
            {
               _loc2_.hide();
            }
         }
      }
      
      private function clickProcess() : void
      {
         hide();
         onClick();
      }
      
      private function hide() : void
      {
         if(clip.parent)
         {
            clip.remove();
         }
         notifys.splice(notifys.indexOf(this),1);
      }
   }
}

