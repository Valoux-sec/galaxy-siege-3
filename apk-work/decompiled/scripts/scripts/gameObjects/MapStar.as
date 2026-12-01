package gameObjects
{
   import engine.MSprite;
   
   public class MapStar extends MSprite
   {
      
      public var phase:Number;
      
      public var step:Number;
      
      public function MapStar()
      {
         super();
      }
      
      override public function constructor() : void
      {
         phase = Random.rnd() * 6.283185307179586;
         step = Random.rnd() * 0.2;
         scaleX = scaleY = 0.5 + Random.rnd() * 0.5;
      }
      
      override public function update() : void
      {
         phase += step;
         scale = 1 + Math.sin(phase) * 0.1;
      }
   }
}

