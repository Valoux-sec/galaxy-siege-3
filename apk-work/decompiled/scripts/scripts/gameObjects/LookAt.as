package gameObjects
{
   import engine.MDisplayObject;
   import engine.MDisplayObjectContainer;
   import engine.MStage;
   
   public class LookAt extends MDisplayObjectContainer
   {
      
      public var lookTo:String;
      
      private var t:MDisplayObject;
      
      public function LookAt()
      {
         super();
      }
      
      override public function constructor() : void
      {
         t = null;
      }
      
      override public function update() : void
      {
         if(!t)
         {
            t = MStage.currentScene.getChildrenByName(lookTo);
         }
         r = Math.atan2(t.y_Global - y_Global,t.x_Global - x_Global) - parent.r_Global;
      }
   }
}

