package gameObjects
{
   import engine.Lib;
   import engine.MMovieClip;
   import engine.MSprite;
   import engine.sound.Sounder;
   
   public class Shield extends Module
   {
      
      public static var damageX:Number;
      
      public static var damageY:Number;
      
      public var shieldName:String;
      
      public var damagSnd:int = 0;
      
      public var d:MSprite;
      
      public function Shield()
      {
         super();
      }
      
      override public function landing() : void
      {
         super.landing();
         if(dragTime)
         {
            d.rSpeed = 0;
            d.r = 0;
         }
         else
         {
            d.r = 6.283185307179586 * Math.random();
         }
      }
      
      override public function onDamage(param1:int) : void
      {
         var _loc2_:MMovieClip = null;
         super.onDamage(param1);
         if(param1 > 0)
         {
            Sounder.snd(damagSnd);
            _loc2_ = Lib.loadObject(shieldName) as MMovieClip;
            _loc2_.x = 0;
            _loc2_.y = 0;
            _loc2_.r = Math.atan2(damageY - y_Global,damageX - x_Global) - r_Global;
            addChild(_loc2_);
         }
      }
   }
}

