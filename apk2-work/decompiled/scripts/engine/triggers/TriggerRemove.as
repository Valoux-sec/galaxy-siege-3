package engine.triggers
{
   import engine.MDisplayObject;
   import engine.system.call;
   
   public class TriggerRemove extends MDisplayObject
   {
      
      public var onDestroy:String;
      
      public function TriggerRemove()
      {
         super();
      }
      
      override public function destructor() : void
      {
         call(onDestroy,this);
      }
   }
}

