package gameObjects
{
   import engine.MMovieClip;
   import engine.sound.Sounder;
   import gameObjects.scenes.GameplayScene;
   
   public class Laser extends Gun
   {
      
      public var e:MMovieClip;
      
      public var l:MMovieClip;
      
      public function Laser()
      {
         super();
      }
      
      override public function landing() : void
      {
         super.landing();
         e = g.getChildrenByName("e") as MMovieClip;
         l = g.getChildrenByName("l") as MMovieClip;
      }
      
      override public function findTarget() : void
      {
         target = getLittlesAlive(GameplayScene.allEnemies,quadRange);
      }
      
      override public function shot() : void
      {
         Sounder.snd(31);
         var _loc1_:Number = Math.sqrt(dist(target));
         e.x = _loc1_;
         l.x = (_loc1_ + gunLen) / 2;
         l.scaleX = (_loc1_ - gunLen) / 8;
         e.play();
         l.play();
         target.onDamage(damage);
      }
   }
}

